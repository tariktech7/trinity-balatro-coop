-- LAN transport for phones and PCs on the same network.
--
-- The phones have no Steam client, so the Steam P2P transport cannot work
-- there. This module implements the same TRINITY.STEAMNET surface over plain
-- TCP on the local network: the host listens, guests discover the lobby through
-- a UDP broadcast of the six-character code (plus a unicast sweep, because iOS
-- cannot broadcast without Apple's multicast entitlement), and every message is
-- relayed through the host when two guests talk to each other.
--
-- It is opt-in: a `lan.json` next to this file turns it on. Without that file
-- the mod keeps using Steam and nothing here runs.
local M = {}
local json = require('json')
local bit = require('bit')
local ok_ffi, ffi = pcall(require, 'ffi')
if not ok_ffi then return M end

local is_windows = ffi.os == 'Windows'
local is_linux = ffi.os == 'Linux' or ffi.os == 'Android'
-- Some ports only report the Apple kernel through LuaJIT. Either signal means
-- UDP broadcast needs the restricted multicast entitlement, so skip it.
local os_name = love and love.system and love.system.getOS and love.system.getOS() or ''
local is_ios = ffi.os == 'iOS' or os_name == 'iOS'
-- Darwin and iOS use sockaddr_in with sin_len at byte 0 and sin_family at
-- byte 1. Writing a 16-bit family there makes bind/connect/sendto fail, so the
-- layout has to be explicit instead of assuming the Linux/Windows struct.
local is_darwin = ffi.os == 'OSX' or ffi.os == 'iOS'
if is_windows then
  ffi.cdef [[
    typedef unsigned long long tr_socket;
    int WSAStartup(unsigned short version, void *data);
    int WSAGetLastError(void);
    typedef struct { uintptr_t fd; short events; short revents; } trinity_wpollfd;
    int WSAPoll(trinity_wpollfd *fds, unsigned long nfds, int timeout);
    tr_socket socket(int domain, int type, int protocol);
    int ioctlsocket(tr_socket s, long cmd, unsigned long *argp);
    int bind(tr_socket s, const void *name, int len);
    int listen(tr_socket s, int backlog);
    tr_socket accept(tr_socket s, void *name, int *len);
    int getsockname(tr_socket s, void *name, int *len);
    int connect(tr_socket s, const void *name, int len);
    int send(tr_socket s, const char *buf, int len, int flags);
    int recv(tr_socket s, char *buf, int len, int flags);
    int recvfrom(tr_socket s, char *buf, int len, int flags, void *from, int *fromlen);
    int sendto(tr_socket s, const char *buf, int len, int flags, const void *to, int tolen);
    int setsockopt(tr_socket s, int level, int name, const char *value, int len);
    int closesocket(tr_socket s);
  ]]
elseif ok_ffi then
  -- ioctl/fcntl are variadic C functions. On arm64 Darwin (iOS) a variadic
  -- callee reads its unnamed arguments from the stack, so a fixed three-argument
  -- declaration hands the flag pointer over in a register the kernel never
  -- reads: FIONBIO silently failed there and the lobby reported "LAN socket
  -- setup failed". Declare them variadic, exactly like the real headers.
  local cdef = [[
    typedef int tr_socket;
    tr_socket socket(int domain, int type, int protocol);
    int ioctl(int fd, unsigned long request, ...);
    int fcntl(int fd, int cmd, ...);
    typedef struct { int fd; short events; short revents; } trinity_pollfd;
    int poll(trinity_pollfd *fds, unsigned long nfds, int timeout);
    int bind(tr_socket s, const void *name, unsigned int len);
    int listen(tr_socket s, int backlog);
    tr_socket accept(tr_socket s, void *name, int *len);
    int getsockname(tr_socket s, void *name, unsigned int *len);
    int connect(tr_socket s, const void *name, unsigned int len);
    long send(tr_socket s, const char *buf, unsigned long len, int flags);
    long recv(tr_socket s, char *buf, unsigned long len, int flags);
    long recvfrom(tr_socket s, char *buf, unsigned long len, int flags, void *from, unsigned int *fromlen);
    long sendto(tr_socket s, const char *buf, unsigned long len, int flags, const void *to, unsigned int tolen);
    int setsockopt(tr_socket s, int level, int name, const void *value, unsigned int len);
    int close(tr_socket s);
  ]]
  if not pcall(ffi.cdef, cdef) then
    -- Another mod may already declare one of these symbols differently. That
    -- must not disable the transport, so define what still can be defined.
    local pieces = {
      'typedef int tr_socket;',
      'tr_socket socket(int domain, int type, int protocol);',
      'int ioctl(int fd, unsigned long request, ...);',
      'int fcntl(int fd, int cmd, ...);',
      'typedef struct { int fd; short events; short revents; } trinity_pollfd;',
      'int poll(trinity_pollfd *fds, unsigned long nfds, int timeout);',
      'int bind(tr_socket s, const void *name, unsigned int len);',
      'int listen(tr_socket s, int backlog);',
      'tr_socket accept(tr_socket s, void *name, int *len);',
      'int getsockname(tr_socket s, void *name, unsigned int *len);',
      'int connect(tr_socket s, const void *name, unsigned int len);',
      'long send(tr_socket s, const char *buf, unsigned long len, int flags);',
      'long recv(tr_socket s, char *buf, unsigned long len, int flags);',
      'long recvfrom(tr_socket s, char *buf, unsigned long len, int flags, void *from, unsigned int *fromlen);',
      'long sendto(tr_socket s, const char *buf, unsigned long len, int flags, const void *to, unsigned int tolen);',
      'int setsockopt(tr_socket s, int level, int name, const void *value, unsigned int len);',
      'int close(tr_socket s);',
    }
    for _, sig in ipairs(pieces) do pcall(ffi.cdef, sig) end
  end
end

-- Interface enumeration, used only to find the local /24 for the unicast
-- sweep. Another mod may have declared the struct differently, so the whole
-- block is optional: without it the sweep falls back to the UDP-connect trick
-- or is skipped, while the sockets keep working.
local has_ifaddrs = false
if not is_windows then
  has_ifaddrs = pcall(ffi.cdef, [[
    typedef struct trinity_ifaddrs {
      struct trinity_ifaddrs *ifa_next;
      char *ifa_name;
      unsigned int ifa_flags;
      void *ifa_addr;
      void *ifa_netmask;
      void *ifa_dstaddr;
      void *ifa_data;
    } trinity_ifaddrs;
    int getifaddrs(trinity_ifaddrs **ifap);
    void freeifaddrs(trinity_ifaddrs *ifa);
  ]])
end

local lib
if is_windows then
  lib = ffi.load('ws2_32')
  local data = ffi.new('char[512]')
  if lib.WSAStartup(0x202, data) ~= 0 then return M end
else
  lib = ffi.C
end

local AF_INET, SOCK_STREAM, SOCK_DGRAM = 2, 1, 2
-- Connected guests that have not introduced themselves yet.
local PENDING_CAP = 16
-- FIONBIO differs per kernel; the Darwin value has the high bit set.
local FIONBIO = is_linux and 0x5421 or 0x8004667e
-- Fallback when the file-control request does not take effect.
local F_SETFL = 4
local O_NONBLOCK = is_linux and 0x0800 or 0x0004
-- send() must never wait for buffer space, even on a socket whose non-blocking
-- flag could not be set: MSG_DONTWAIT is fixed-argument and ABI-safe.
local SEND_FLAGS = is_windows and 0 or (is_linux and 0x40 or 0x80)
-- A non-blocking connect() reports "still in progress" through the platform
-- error code. Anything else is a real refusal and must not be retried forever.
local CONNECT_DONE = is_windows and 10056 or (is_linux and 106 or 56)
local CONNECT_PENDING = is_windows and { [10035] = true, [10036] = true, [10037] = true }
  or (is_linux and { [11] = true, [115] = true, [114] = true }
  or { [35] = true, [36] = true, [37] = true })
-- A send that cannot take the whole frame keeps its place for the next frame.
local SEND_PENDING = is_windows and { [10035] = true, [10004] = true }
  or (is_linux and { [11] = true, [4] = true } or { [35] = true, [4] = true })
local function would_block(err)
  if is_windows then return err == 10035 or err == 10004 end
  if is_linux then return err == 11 or err == 4 end
  return err == 35 or err == 4
end
local PLATFORM = is_windows and { socket = 0xffff, reuse = 0x0004, broadcast = 0x0020 }
  or (is_linux and { socket = 1, reuse = 2, broadcast = 6 }
  or { socket = 0xffff, reuse = 0x0004, broadcast = 0x0020 })
local SOL_SOCKET, SO_REUSEADDR, SO_BROADCAST = PLATFORM.socket, PLATFORM.reuse, PLATFORM.broadcast
local TCP_PORT, UDP_PORT = 47830, 47831
-- iOS shows its local-network prompt the first time a socket is used. A window
-- that expires while the prompt is still open would look exactly like the
-- reported "discovery unavailable" bug, so the phone search waits longer and
-- gets one more window before it gives up.
local DISCOVERY_S, IOS_DISCOVERY_S = 3, 8
local ios_simulated = false
-- Test seam: run the phone search (long window, one retry) on any host.
function M._simulate_ios(value) ios_simulated = value == true end
local function phone_search() return is_ios or ios_simulated end
local function discovery_window() return phone_search() and IOS_DISCOVERY_S or DISCOVERY_S end
-- A /24 sweep is up to 254 packets, so it runs less often than the broadcast.
-- The number of rounds follows the search window (about three on desktop, eight
-- on a phone).
local SWEEP_INTERVAL = 1.0
-- The LAN browser keeps one socket open while the join page is visible. The
-- list is live: every open host answers a discover query, so it fills within a
-- second. Entries leave the list when they stop answering, but stay joinable
-- from the cache for a while so a tap that arrives late still works.
local BROWSE_QUERY_S = 0.6
-- 253 packets cost a few milliseconds, so the whole-subnet round runs less
-- often than the broadcast. The first round is immediate, so a lobby is listed
-- at once; later hosts appear within this interval.
local BROWSE_SWEEP_S = 2.5
local BROWSE_TTL = 4
local BROWSE_CACHE_S = 20
-- ICMP port unreachable from a dead sweep address arrives as a one-shot socket
-- error and must not end a discovery read round. 10054 is Winsock's
-- WSAECONNRESET, 104/61 are Darwin's ECONNRESET/ECONNREFUSED and 111 Linux's
-- ECONNREFUSED.
local UDP_TRANSIENT = { [10054] = true, [104] = true, [61] = true, [111] = true }

local function now()
  if G and G.TIMERS and G.TIMERS.REAL then return G.TIMERS.REAL end
  return os.clock()
end

local function trace(step)
  if TRINITY and TRINITY.trace then TRINITY.trace(step) end
end

-- Pure byte layout so the Darwin branch can be checked on any test host.
-- Non-Darwin: [family low, family high, port high, port low, a, b, c, d].
-- Darwin:     [sin_len=16, sin_family, port high, port low, a, b, c, d].
local function address_bytes(ip, port, darwin)
  local a, b, c, d = tostring(ip):match('^(%d+)%.(%d+)%.(%d+)%.(%d+)$')
  port = port % 65536
  return {
    darwin and 16 or AF_INET,
    darwin and AF_INET or 0,
    math.floor(port / 256), port % 256,
    tonumber(a), tonumber(b), tonumber(c), tonumber(d),
  }
end
M._address_bytes = address_bytes
-- Values the socket tests pin, so the platform constants cannot drift unseen.
M._net = { fionbio = FIONBIO, connect_done = CONNECT_DONE, windows = is_windows,
  linux = is_linux, darwin = is_darwin }

local function sockaddr(ip, port)
  local addr = ffi.new('unsigned char[16]')
  local bytes = address_bytes(ip, port, is_darwin)
  -- The remaining eight bytes are the zero padding of sockaddr_in.
  for i = 1, #bytes do addr[i - 1] = bytes[i] end
  return addr
end

local function address_text(addr)
  local bytes = ffi.cast('unsigned char*', addr)
  return string.format('%d.%d.%d.%d', bytes[4], bytes[5], bytes[6], bytes[7])
end

local function ip_text(value)
  return string.format('%d.%d.%d.%d', math.floor(value / 16777216) % 256,
    math.floor(value / 65536) % 256, math.floor(value / 256) % 256, value % 256)
end

local function ip_value(ip)
  local a, b, c, d = tostring(ip or ''):match('^(%d+)%.(%d+)%.(%d+)%.(%d+)$')
  if not a then return nil end
  a, b, c, d = tonumber(a), tonumber(b), tonumber(c), tonumber(d)
  if a > 255 or b > 255 or c > 255 or d > 255 then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

-- RFC 1918 only: sweeping a public range would send the code to strangers.
local function private_ip(ip)
  local a, b = tostring(ip or ''):match('^(%d+)%.(%d+)%.')
  a, b = tonumber(a), tonumber(b)
  if not a then return false end
  if a == 10 then return true end
  if a == 172 and b and b >= 16 and b <= 31 then return true end
  return a == 192 and b == 168
end

-- Every host address of this device's own subnet, never the network or
-- broadcast address and never the device itself. A directed broadcast
-- (x.x.x.255) is never included: iOS refuses it without the entitlement. A
-- subnet wider than /24 is narrowed to the /24 that contains the device so one
-- round stays bounded.
local function sweep_targets(ip, mask)
  if not private_ip(ip) then return {} end
  local value = ip_value(ip)
  local netmask = ip_value(mask) or 0
  local prefix = 0
  for bit_index = 31, 0, -1 do
    if math.floor(netmask / 2 ^ bit_index) % 2 == 1 then prefix = prefix + 1 else break end
  end
  if prefix < 24 then prefix = 24 end
  if prefix > 30 then return {} end
  local size = 2 ^ (32 - prefix)
  local network = math.floor(value / size) * size
  local out = {}
  for target = network + 1, network + size - 2 do
    if target ~= value then
      out[#out + 1] = ip_text(target)
      if #out >= 254 then break end
    end
  end
  return out
end
M._sweep_targets = sweep_targets

-- Must never return true for a socket that can still block. A blocking
-- accept()/recv() freezes the whole game inside Game:update, which is exactly
-- what "Create Lobby" did on iOS and macOS.
local blocking = {}
local nonblock_reported = false
local nonblock_ok_reported = false
local simulate_blocking = false
-- Test seam for the iOS path: no broadcast at all, unicast sweep only.
local broadcast_off = false
function M._simulate_no_broadcast(value) broadcast_off = value == true end
-- Test seam: pretend the platform refuses the non-blocking flag, so the
-- degraded path (poll-guarded reads, MSG_DONTWAIT sends) stays covered.
function M._simulate_blocking(value) simulate_blocking = value == true end

-- Returns the mechanism that worked ('ioctl', 'fcntl', 'ioctlsocket') or nil.
local function set_nonblocking_mode(sock)
  if simulate_blocking then return nil end
  if is_windows then
    local flag = ffi.new('unsigned long[1]', 1)
    -- FIONBIO has the high bit set; LuaJIT must see it as a signed 32-bit long.
    -- The symbol lookup stays inside the closure: a missing declaration must
    -- degrade, not raise.
    local called, result = pcall(function() return lib.ioctlsocket(sock, bit.tobit(FIONBIO), flag) end)
    if called and result == 0 then return 'ioctlsocket' end
    return nil
  end
  -- Both calls are variadic, so the flag must be a cdata value: a plain Lua
  -- number would be passed as a double and arrive as garbage.
  local flag = ffi.new('int[1]', 1)
  local called, result = pcall(function() return lib.ioctl(sock, FIONBIO, flag) end)
  if called and result == 0 then return 'ioctl' end
  local flags = ffi.new('int', O_NONBLOCK)
  called, result = pcall(function() return lib.fcntl(sock, F_SETFL, flags) end)
  if called and result ~= -1 then return 'fcntl' end
  return nil
end

local function set_nonblocking(sock)
  return set_nonblocking_mode(sock) ~= nil
end
M._set_nonblocking = set_nonblocking

-- Frames waiting for room in a socket, keyed by the socket.
local outbox = {}
local function close_socket(sock)
  if not sock then return end
  local key = tostring(sock)
  outbox[key] = nil;blocking[key] = nil
  if is_windows then lib.closesocket(sock) else lib.close(sock) end
end

local function bad_socket(sock)
  local value = tonumber(sock)
  return value == nil or value < 0 or value == 18446744073709551615
end

-- The only way this module creates a socket. A socket the platform refuses to
-- switch stays usable: reads wait for the poll guard and sends pass
-- MSG_DONTWAIT, so a refused flag is a traced degradation instead of a lobby
-- that cannot start (the "LAN socket setup failed" report).
local function last_error()
  if is_windows then return tonumber(lib.WSAGetLastError()) end
  return ffi.errno()
end

local socket_error
local function open_socket(domain, kind)
  local called, sock = pcall(function() return lib.socket(domain, kind, 0) end)
  if not called then trace('lan:socket:missing'); return nil end
  if bad_socket(sock) then
    -- Read the errno at the failing call, before any trace write can clobber it.
    socket_error = last_error()
    trace('lan:socket:failed')
    return nil
  end
  local mode = set_nonblocking_mode(sock)
  if mode then
    -- Trace the first successful mechanism too: a device report must show
    -- whether the arm64 variadic declaration actually took effect.
    if not nonblock_ok_reported then
      nonblock_ok_reported = true;trace('lan:nonblock:'..mode)
    end
  else
    blocking[tostring(sock)] = true
    if not nonblock_reported then nonblock_reported = true;trace('lan:nonblock:off') end
  end
  return sock
end

-- connect() never blocks here: it either completes, is retried next frame or
-- fails. Used for the direct host-IP join where the address may be wrong.
local function start_connect(sock, ip, port)
  if blocking[tostring(sock)] then
    -- Without the non-blocking flag a connect() to a silent address would hold
    -- the frame loop for the kernel timeout.
    trace('lan:connect:blocking')
    return 'failed'
  end
  if lib.connect(sock, sockaddr(ip, port), 16) == 0 then return 'connected' end
  local err = last_error()
  if err == CONNECT_DONE then return 'connected' end
  if CONNECT_PENDING[err] then return 'pending' end
  return 'failed'
end

-- getifaddrs reports the address and the real netmask, which is what the sweep
-- needs. The declaration is optional (see above); a failure only disables the
-- lookup, never the sockets.
local function interface_ipv4()
  if not has_ifaddrs then return nil, 'no-ifaddrs' end
  local list = ffi.new('trinity_ifaddrs *[1]')
  local called, result = pcall(function() return lib.getifaddrs(list) end)
  if not called or result ~= 0 or list[0] == nil then return nil, 'no-ifaddrs' end
  local first
  local entry = list[0]
  while entry ~= nil do
    local addr, netmask = entry.ifa_addr, entry.ifa_netmask
    if addr ~= nil and netmask ~= nil then
      local family = ffi.cast('unsigned char*', addr)
      -- Darwin puts sin_family in byte 1 (after sin_len); Linux uses byte 0.
      if (is_darwin and family[1] or family[0]) == AF_INET then
        local ip = address_text(addr)
        if ip:sub(1, 4) ~= '127.' and private_ip(ip) then
          local name = entry.ifa_name ~= nil and ffi.string(entry.ifa_name) or ''
          -- Never sweep a cellular interface: the queries cannot reach a LAN
          -- host and would spend metered traffic. A phone with Wi-Fi off has no
          -- subnet to search, which is reported as "no LAN lobby".
          if not name:match('^pdp_ip') and not name:match('^rmnet') and not name:match('^ccmni')
            and not name:match('^clat') and not name:match('^ipsec') and not name:match('^utun') then
            local found = { ip = ip, mask = address_text(netmask) }
            -- Prefer Wi-Fi/Ethernet over a hotspot or bridge interface.
            if name:match('^en') or name:match('^wlan') then first = found; break end
            first = first or found
          end
        end
      end
    end
    entry = entry.ifa_next
  end
  pcall(function() lib.freeifaddrs(list[0]) end)
  if not first then return nil, 'no-private-ip' end
  return first.ip, first.mask
end

-- Returns ip, netmask on success and nil, reason on failure. The reason goes
-- into the trace: a device report must distinguish a rejected declaration from
-- a cellular-only phone, or the next failure is undiagnosable.
local function local_ipv4()
  local ip, second = interface_ipv4()
  if ip then return ip, second end
  -- Fallback without getifaddrs: a connected UDP socket sends nothing, it only
  -- makes the kernel pick the source address that getsockname then reports.
  local sock = open_socket(AF_INET, SOCK_DGRAM)
  if not sock then return nil, 'no-socket' end
  local found
  -- Windows has no getifaddrs here. This path only adds a PC guest for a phone
  -- host: a Windows guest can always broadcast, which a phone host cannot hear.
  for _, probe in ipairs({ '192.0.2.1', '8.8.8.8' }) do
    local called, result = pcall(function() return lib.connect(sock, sockaddr(probe, 9), 16) end)
    if called and result == 0 then
      local addr = ffi.new('unsigned char[16]')
      local len = is_windows and ffi.new('int[1]', 16) or ffi.new('unsigned int[1]', 16)
      if lib.getsockname(sock, addr, len) == 0 then found = address_text(addr) end
      break
    end
  end
  close_socket(sock)
  if found and found ~= '0.0.0.0' then return found, '255.255.255.0' end
  return nil, second or 'no-route'
end
M._local_ipv4 = local_ipv4

-- Belt and braces: even if a platform ignored the non-blocking flag, never call
-- accept()/recv() on a socket the kernel has not marked readable. This makes a
-- stalled frame impossible instead of merely unlikely.
local poll_unavailable = false
local function poll_warning()
  if poll_unavailable then return end
  poll_unavailable = true
  trace('lan:poll:unavailable')
end

local function readable(sock)
  if not sock then return false end
  local ok, n = pcall(function()
    -- Winsock has no POLLIN value; it defines POLLRDNORM (0x0100) and treats a
    -- raw 1 as POLLERR, which makes WSAPoll fail the whole request.
    local events = is_windows and 0x0100 or 1
    if is_windows then
      local fds = ffi.new('trinity_wpollfd[1]')
      fds[0].fd = sock
      fds[0].events = events
      return tonumber(lib.WSAPoll(fds, 1, 0))
    end
    local fds = ffi.new('trinity_pollfd[1]')
    fds[0].fd = sock
    fds[0].events = events
    return tonumber(lib.poll(fds, 1, 0))
  end)
  -- No poll on this host, or the call failed (unsupported handle, closed
  -- socket): fall back to the non-blocking flag rather than starving the
  -- socket, and say so once so the trace never hides a missing guard.
  if not ok or n == nil or n < 0 then
    poll_warning()
    -- A socket whose non-blocking flag was refused must never reach accept() or
    -- recv() on an unanswerable poll: that is the original freeze.
    if blocking[tostring(sock)] then return false end
    return true
  end
  return n ~= 0
end
M._readable = readable

-- Same guard for writes: Windows has no MSG_DONTWAIT, so a socket whose flag
-- was refused must ask the kernel for room before send().
local function writable(sock)
  if not sock then return false end
  local ok, n = pcall(function()
    local events = is_windows and 0x0010 or 4
    if is_windows then
      local fds = ffi.new('trinity_wpollfd[1]')
      fds[0].fd = sock
      fds[0].events = events
      return tonumber(lib.WSAPoll(fds, 1, 0))
    end
    local fds = ffi.new('trinity_pollfd[1]')
    fds[0].fd = sock
    fds[0].events = events
    return tonumber(lib.poll(fds, 1, 0))
  end)
  if not ok or n == nil or n < 0 then
    if blocking[tostring(sock)] then return false end
    return true
  end
  return n ~= 0
end
M._writable = writable

-- Test seam for the connect state machine: a second connect() on an already
-- established socket must report 'connected' (the EISCONN branch).
function M._probe_connect(ip, port, keep)
  local sock = open_socket(AF_INET, SOCK_STREAM)
  if not sock then return nil end
  local state
  for _ = 1, 2000 do
    state = start_connect(sock, ip, port)
    if state ~= 'pending' then break end
  end
  local again = state == 'connected' and start_connect(sock, ip, port) or nil
  -- `keep` leaves the connection open for the pre-hello cap test; the owner
  -- closes it then.
  if not keep then close_socket(sock) end
  return state, again
end

-- A non-blocking send may take only part of a frame. Keep the rest instead of
-- treating a full buffer as a broken peer: it is a delay, not a disconnect.
local function flush_socket(sock)
  local key = tostring(sock)
  local entry = outbox[key]
  if not entry or #entry.text == 0 then outbox[key] = nil; return true end
  if is_windows and blocking[key] and not writable(sock) then return true end
  while #entry.text > 0 do
    local n = tonumber(lib.send(sock, entry.text, #entry.text, SEND_FLAGS))
    if not n then return false end
    if n <= 0 then
      if SEND_PENDING[last_error()] then return true end
      return false
    end
    entry.text = entry.text:sub(n + 1)
  end
  outbox[key] = nil
  return true
end

local function write_frame(sock, text)
  local key = tostring(sock)
  local entry = outbox[key]
  if not entry then entry = { sock = sock, text = '' }; outbox[key] = entry end
  entry.text = entry.text .. text .. '\n'
  -- A peer that never drains must not grow the queue without bound.
  if #entry.text > 1048576 then outbox[key] = nil; return false end
  return flush_socket(sock)
end

local function new_id()
  local random = (love and love.math and love.math.random) or math.random
  local value = tostring(os.time()) .. string.format('%07d', random(0, 9999999))
  if #value < 17 then value = value .. string.rep('0', 17 - #value) end
  return value:sub(1, 17)
end

local Transport = {}
Transport.__index = Transport
M.kind = 'lan'

function M.new(settings)
  settings = settings or {}
  local self = setmetatable({}, Transport)
  self.name = settings.name or 'TRINITY player'
  self.code = settings.code
  self.id = settings.id or new_id()
  self.role = settings.role or 'guest'
  self.tcp_port = settings.port or TCP_PORT
  self.udp_port = settings.udp_port or (settings.port and settings.port + 1) or UDP_PORT
  -- Optional unicast fallback: the guest connects straight to this host IP.
  -- iOS needs Apple's multicast entitlement for UDP broadcast, so this path is
  -- the one that works with a plain free-Apple-ID sideload.
  self.direct_host = settings.host
  if self.direct_host == '' then self.direct_host = nil end
  self.peers = {}
  self.peer_of = {}
  self.inbox = {}
  self.buffers = {}
  self.open = true
  self.host_id = settings.host_id
  self.find = nil
  self.browse = nil
  -- Cached adverts from the browser, keyed by lobby code.
  self.browse_cache = {}
  -- Set when a whole sweep round could not be sent: iOS blocks the local
  -- network until the player allows it, which looks exactly like an empty list.
  self.send_blocked = false
  -- Lobbies of another build seen by the browser, keyed by code with the time
  -- of their last answer. They are never listed (a join would fail the
  -- fingerprint check), but saying so beats an empty list.
  self.foreign_cache = {}
  self.advert = nil
  self.listener = nil
  self.udp = nil
  self.loopback = settings.loopback == true
  -- Set by tests and by a caller that already knows the address; otherwise the
  -- sweep resolves it from the interface on its first round.
  self.local_ip = settings.local_ip
  if self.local_ip == '' then self.local_ip = nil end
  self.local_mask = settings.local_mask or (self.local_ip and '255.255.255.0' or nil)
  -- A caller-supplied address stays; a resolved one is refreshed for every
  -- search, because Wi-Fi can be switched off while the game keeps running.
  self.local_ip_fixed = self.local_ip ~= nil
  return self
end

function Transport:available()
  return true
end

function Transport:failure_code()
  return nil
end

function Transport:my_id()
  return self.id
end

function Transport:my_name()
  return self.name
end

-- ---------------------------------------------------------------- discovery

function Transport:start_udp(port)
  -- iOS 16+ gates UDP broadcast behind Apple's multicast entitlement, which a
  -- free sideload does not have. The socket is still opened: a unicast query
  -- and its reply need no entitlement, and a phone host that never opens it
  -- cannot be found at all. Only broadcast is platform-gated here.
  local sock = open_socket(AF_INET, SOCK_DGRAM)
  if not sock then trace('lan:udp:no-socket'); return nil end
  local yes = ffi.new('int[1]', 1)
  lib.setsockopt(sock, SOL_SOCKET, SO_REUSEADDR, ffi.cast('const char*', yes), ffi.sizeof(yes))
  if not is_ios then
    lib.setsockopt(sock, SOL_SOCKET, SO_BROADCAST, ffi.cast('const char*', yes), ffi.sizeof(yes))
  end
  local addr = sockaddr('0.0.0.0', port)
  if lib.bind(sock, addr, 16) ~= 0 then
    -- Keep the errno for the caller's message; a used port is the usual reason.
    socket_error = last_error()
    trace('lan:udp:no-bind')
    close_socket(sock)
    return nil
  end
  return sock
end

-- Host: answer code queries on the LAN with the address and token of this lobby.
function Transport:directory_host(code, token, fingerprint, done)
  trace('lan:host:start')
  -- One host, one listener: a repeated call must not orphan the previous
  -- socket, which would keep accepting connections nobody polls.
  if self.listener then close_socket(self.listener); self.listener = nil end
  if self.host_socket then close_socket(self.host_socket); self.host_socket = nil end
  if self.udp then close_socket(self.udp); self.udp = nil end
  self.role = 'host'
  self.code = code
  self.listener = open_socket(AF_INET, SOCK_STREAM)
  if not self.listener then
    trace('lan:host:no-socket')
    done(nil, 'LAN socket setup failed (errno '..tostring(socket_error or last_error())..')'); return
  end
  trace('lan:host:socket')
  local yes = ffi.new('int[1]', 1)
  lib.setsockopt(self.listener, SOL_SOCKET, SO_REUSEADDR, ffi.cast('const char*', yes), ffi.sizeof(yes))
  if lib.bind(self.listener, sockaddr('0.0.0.0', self.tcp_port), 16) ~= 0 then
    trace('lan:host:busy')
    close_socket(self.listener); self.listener = nil; done(nil, 'LAN port ' .. self.tcp_port .. ' is busy'); return
  end
  trace('lan:host:bound')
  lib.listen(self.listener, 8)
  trace('lan:host:listening')
  -- Discovery is optional. iOS cannot broadcast without Apple's multicast
  -- entitlement, but the TCP listener and the unicast answer still work.
  self.udp = self:start_udp(self.udp_port)
  trace(self.udp and 'lan:host:udp' or 'lan:host:no-udp')
  self.advert = { t = 'trinity-lan', code = code, host = self.id, token = token,
                  fingerprint = fingerprint, port = self.tcp_port, name = self.name }
  trace('lan:host:done')
  done({ code = code })
end

function Transport:answer_queries()
  if not self.udp or not self.advert or not self.open then return end
  local buffer = ffi.new('char[512]')
  local reads = 0
  while reads < 32 and readable(self.udp) do
    local from = ffi.new('unsigned char[16]')
    local len = ffi.new('unsigned int[1]', 16)
    local n = tonumber(lib.recvfrom(self.udp, buffer, 512, 0, from, len))
    reads = reads + 1
    if not n then
      -- A guest that vanished leaves an ICMP error on this socket; it must not
      -- abort the rest of this round's queries.
      if not UDP_TRANSIENT[last_error()] then break end
    elseif n <= 0 then
      break
    else
      local ok, query = pcall(json.decode, ffi.string(buffer, n))
      -- A discover query has no code: the browser asks every open lobby in the
      -- network. A coded query still has to match this host exactly.
      local wanted = ok and type(query) == 'table'
        and ((query.t == 'trinity-lan-query' and query.code == self.advert.code)
          or query.t == 'trinity-lan-discover')
      if wanted then
        if not self.query_seen then self.query_seen = true; trace('lan:host:query') end
        if is_windows and blocking[tostring(self.udp)] and not writable(self.udp) then break end
        -- A code-less reply names the lobby but keeps the join token private:
        -- the guest fetches it over TCP with the lookup the direct join uses.
        local advert = self.advert
        if query.t == 'trinity-lan-discover' then
          advert = { t = advert.t, code = advert.code, host = advert.host,
                     name = advert.name, port = advert.port, fingerprint = advert.fingerprint }
        end
        local reply = json.encode(advert)
        lib.sendto(self.udp, reply, #reply, SEND_FLAGS, from, len[0])
      end
    end
  end
end

-- Guest: broadcast and sweep the code, connect to the first matching host.
function Transport:directory_find(code, done)
  -- A second search must answer the first job instead of dropping its socket.
  if self.find then self:abort_find('LAN search cancelled') end
  -- The cache survives the browser, so this only frees its socket.
  if self.browse then self:directory_browse_stop() end
  if not self.local_ip_fixed then self.local_ip, self.local_mask = nil, nil end
  self.find = { code = code, done = done, at = now(), next_send = 0 }
  if self.direct_host then
    if type(self.direct_host) ~= 'string' or not self.direct_host:match('^%d+%.%d+%.%d+%.%d+$') then
      self.find = nil; done(nil, 'LAN host address is invalid'); return
    end
    self.find.direct = true
    self.find.address, self.find.port = self.direct_host, self.tcp_port
    -- A wrong, switched-off or firewalled address must not block connect().
    local state = self:begin_connect(self.direct_host, self.tcp_port)
    if state == 'failed' then self:abort_find('LAN host did not accept the connection'); return end
    if state == 'pending' then self.find.connecting = true; return end
    if not self:send_lookup(code) then self:abort_find('LAN host did not accept the lookup'); return end
    return
  end
  -- A lobby the browser just listed is joined straight from its advert: the
  -- address and fingerprint are known and the token comes from the lookup, so
  -- no second search runs.
  local known = self.browse_cache and self.browse_cache[code]
  if known and now() - known.at <= BROWSE_CACHE_S then
    local job = self.find
    -- The listing carries no token, so the lobby info is fetched over TCP with
    -- the same lookup the configured-host join uses.
    job.direct = true
    job.from_browse = true
    job.address, job.port = known.ip, known.port
    local state = self:begin_connect(known.ip, known.port, known.host)
    if state == 'pending' then job.connecting = true; return end
    if state == 'connected' then self:complete_connect(job); return end
    -- The listed host stopped listening: forget it and search normally.
    self.browse_cache[code] = nil
    job.direct, job.from_browse = nil, nil
    trace('lan:browse:stale')
  end
  if not self.udp then
    self.udp = self:start_udp(0)
    if not self.udp then
      self.find = nil
      -- The errno names the real reason; the sweep itself cannot fail here.
      done(nil, 'LAN discovery unavailable (errno ' .. tostring(socket_error or last_error()) .. ')')
      return
    end
  end
end

-- Shared sender for the code search and the browser. One guard covers the
-- whole round: a blocking socket without room must not stall the frame, and
-- asking per packet would multiply the syscalls.
function Transport:probe(job, text, sweep_interval)
  local udp = job.sock
  if not udp then return end
  if is_windows and blocking[tostring(udp)] and not writable(udp) then return end
  local function send(ip)
    local n = tonumber(lib.sendto(udp, text, #text, SEND_FLAGS, sockaddr(ip, self.udp_port), 16))
    return n ~= nil and n >= 0
  end
  -- Loopback is the local/test mode: it must not touch the network.
  if self.loopback then send('127.0.0.1'); return end
  -- Broadcast is the fast path where the platform allows it.
  if not is_ios and not broadcast_off then send('255.255.255.255') end
  -- Unicast sweep. iOS cannot send broadcast without Apple's multicast
  -- entitlement, and an iPhone host cannot receive one either, so this is the
  -- only discovery that works between two sideloaded phones.
  if job.next_sweep == nil or now() >= job.next_sweep then
    job.next_sweep = now() + (sweep_interval or SWEEP_INTERVAL)
    if not self.local_ip then
      local reason
      self.local_ip, self.local_mask, reason = local_ipv4()
      -- Kept for the menu: a phone without Wi-Fi must say so instead of
      -- showing an empty lobby list.
      self.sweep_reason = self.local_ip and nil or reason
      trace(self.local_ip and 'lan:sweep:local' or 'lan:sweep:' .. tostring(reason))
    end
    if self.local_ip then
      local targets = M._sweep_targets(self.local_ip, self.local_mask)
      if not job.sweep_reported then
        job.sweep_reported = true
        trace('lan:sweep:targets:' .. #targets)
      end
      local failures, last = 0, nil
      for _, target in ipairs(targets) do
        if not send(target) then failures = failures + 1; last = last_error() end
      end
      -- A dead address is not a send failure: the kernel reports it later as
      -- an ICMP error. A whole round that cannot leave means the local network
      -- is blocked (iOS privacy settings) or the phone has no route.
      if #targets >= 8 and failures * 2 > #targets then
        self.send_blocked = true
        if not job.send_blocked then job.send_blocked = true; trace('lan:sweep:blocked:' .. tostring(last or 0)) end
      end
    end
  end
end

function Transport:send_query()
  local job = self.find
  if not job or not self.udp then return end
  job.sock = self.udp
  self:probe(job, json.encode({ t = 'trinity-lan-query', code = job.code }), SWEEP_INTERVAL)
  job.next_send = now() + 0.5
end

-- A browsed lobby that stopped answering is dropped from the cache and the
-- normal coded search runs instead of reporting the configured-host error.
function Transport:restart_search(job)
  if self.host_socket then close_socket(self.host_socket); self.host_socket = nil end
  if self.browse_cache then self.browse_cache[job.code] = nil end
  job.from_browse, job.info, job.connecting, job.direct = nil, nil, nil, nil
  job.address, job.port = nil, nil
  job.at, job.next_send, job.next_sweep = now(), 0, nil
  trace('lan:browse:stale')
  if not self.udp then
    self.udp = self:start_udp(0)
    if not self.udp then
      self.find = nil
      job.done(nil, 'LAN discovery unavailable (errno ' .. tostring(socket_error or last_error()) .. ')')
      return nil
    end
  end
  return true
end

-- Every failed search goes through here: close the socket, drop the job and
-- answer it exactly once. Never leaves a socket or a silent caller behind.
function Transport:abort_find(message)
  local sock = self.host_socket
  self.host_socket = nil
  if sock then close_socket(sock) end
  self:close_discovery()
  local job = self.find
  self.find = nil
  if job and job.done then job.done(nil, message) end
end

-- Guest: open a non-blocking TCP connection. Returns 'connected', 'pending' or
-- 'failed'; the caller finishes a pending handshake from poll_discovery.
function Transport:begin_connect(ip, port, host_id)
  local sock = open_socket(AF_INET, SOCK_STREAM)
  if not sock then return 'failed' end
  self.host_socket = sock
  self.host_id = host_id or self.host_id
  local state = start_connect(sock, ip, port)
  if state == 'failed' then
    close_socket(sock); self.host_socket = nil
  end
  return state
end

-- The TCP handshake finished. A direct join still asks for the lobby info; a
-- discovery reply already carries it, so that job can be answered right away.
function Transport:complete_connect(job)
  if job.direct then
    if not self:send_lookup(job.code) then return self:abort_find('LAN host did not accept the lookup') end
    -- The info answer gets its own window instead of the connect attempt's.
    job.at = now()
    return true
  end
  if not self:send_frame(self.host_socket, { t = 'hello', id = self.id, name = self.name }) then
    return self:abort_find('LAN handshake failed')
  end
  self.host_id = job.info.host
  self:close_discovery()
  self.find = nil
  job.done(job.info)
  return true
end

function Transport:poll_discovery()
  local job = self.find
  if not job then return end
  if job.connecting then
    if not self.host_socket then return self:abort_find('LAN search cancelled') end
    local state = start_connect(self.host_socket, job.address, job.port)
    if state == 'connected' then
      job.connecting = nil
      return self:complete_connect(job)
    elseif state == 'failed' or now() - job.at > discovery_window() then
      if job.from_browse then return self:restart_search(job) end
      return self:abort_find(state == 'failed' and 'LAN host did not accept the connection'
        or 'No answer from the configured LAN host')
    end
    return
  end
  if job.direct then
    if now() - job.at > discovery_window() then
      -- A browsed lobby that stopped answering restarts the code search; the
      -- configured-host wording would blame a lan.json field nobody set.
      if job.from_browse then return self:restart_search(job) end
      self:abort_find('No answer from the configured LAN host')
    end
    return
  end
  if now() >= job.next_send then self:send_query() end
  local buffer = ffi.new('char[2048]')
  local reads = 0
  while reads < 32 and readable(self.udp) do
    local from = ffi.new('unsigned char[16]')
    local len = ffi.new('unsigned int[1]', 16)
    local n = tonumber(lib.recvfrom(self.udp, buffer, 2048, 0, from, len))
    reads = reads + 1
    if not n then
      -- A dead address in the sweep answers with ICMP port unreachable, which
      -- the kernel reports once as a socket error. The host's reply can be
      -- queued behind it, so only a real error ends this round.
      if not UDP_TRANSIENT[last_error()] then break end
    elseif n <= 0 then
      break
    else
      local ok, reply = pcall(json.decode, ffi.string(buffer, n))
      if ok and type(reply) == 'table' and reply.t == 'trinity-lan' and reply.code == job.code then
        local ip = address_text(from)
        self:close_discovery()
        job.address, job.port = ip, reply.port
        job.info = { host = reply.host, token = reply.token, fingerprint = reply.fingerprint, name = reply.name }
        local state = self:begin_connect(ip, reply.port, reply.host)
        if state == 'failed' then self:abort_find('LAN host did not accept the connection'); return end
        if state == 'pending' then job.connecting = true; return end
        self:complete_connect(job)
        return
      end
    end
  end
  if now() - job.at > discovery_window() then
    -- The first phone search can spend its whole window behind the local-network
    -- prompt. One more window beats failing while the user is still answering.
    if phone_search() and not job.retried then
      job.retried = true
      job.at = now()
      job.next_send = 0
      job.next_sweep = now() + SWEEP_INTERVAL
      trace('lan:sweep:retry')
      return
    end
    self:abort_find('No LAN lobby found for this code')
  end
end

function Transport:close_discovery()
  if self.udp and self.role ~= 'host' then close_socket(self.udp); self.udp = nil end
end

-- --------------------------------------------------------------- browser

-- The join list: every cached advert that answered recently, newest list
-- sorted by host name so two taps cannot reorder rows under the player.
function Transport:browse_entries()
  local out, at = {}, now()
  for _, entry in pairs(self.browse_cache or {}) do
    if at - entry.at <= BROWSE_TTL then out[#out + 1] = entry end
  end
  table.sort(out, function(a, b)
    if a.name ~= b.name then return tostring(a.name) < tostring(b.name) end
    return a.code < b.code
  end)
  return out
end

function Transport:remember(reply, ip)
  self.browse_cache[reply.code] = { code = reply.code, host = reply.host,
    fingerprint = reply.fingerprint, name = reply.name, ip = ip,
    port = tonumber(reply.port) or self.tcp_port, at = now() }
end

-- Only an actual change rebuilds the menu, so a 60 Hz poll cannot flicker it.
function Transport:browse_report()
  local job = self.browse
  if not job or not job.done then return end
  local list = self:browse_entries()
  -- The blocked flag and the foreign count belong to the signature too: both
  -- change without adding an entry, and the menu has to see them.
  local parts = { 'blocked:' .. tostring(self.send_blocked == true),
                  'foreign:' .. tostring(self:lan_foreign()),
                  -- Wi-Fi can disappear while the page is open; the hint has to
                  -- reach the menu even though the list stays empty.
                  'reason:' .. tostring(self.sweep_reason) }
  for _, entry in ipairs(list) do parts[#parts + 1] = entry.code .. ':' .. tostring(entry.name) end
  local signature = table.concat(parts, '|')
  if signature == job.signature then return end
  job.signature = signature
  job.done(list)
end

-- Guest: list every open lobby of this network. `fingerprint` keeps lobbies of
-- another build out of the list instead of offering a join that must fail.
function Transport:directory_browse(fingerprint, on_update)
  self:directory_browse_stop()
  local sock = self:start_udp(0)
  if not sock then
    local reason = tostring(socket_error or last_error())
    trace('lan:browse:no-socket')
    if on_update then on_update({}, true, 'LAN discovery unavailable (errno ' .. reason .. ')') end
    return nil
  end
  if not self.local_ip_fixed then self.local_ip, self.local_mask = nil, nil end
  self.browse = { sock = sock, fingerprint = fingerprint, done = on_update, foreign_codes = {},
                  at = now(), next_query = 0, next_sweep = nil, signature = false }
  trace('lan:browse:start')
  self:poll_browse()
  return true
end

function Transport:directory_browse_stop()
  local job = self.browse
  self.browse = nil
  if job then
    if job.sock then close_socket(job.sock) end
    trace('lan:browse:stop')
  end
end

function Transport:poll_browse()
  local job = self.browse
  if not job then return end
  local at = now()
  if at >= job.next_query then
    self:probe(job, json.encode({ t = 'trinity-lan-discover' }), BROWSE_SWEEP_S)
    job.next_query = at + BROWSE_QUERY_S
  end
  local buffer = ffi.new('char[2048]')
  local reads, changed = 0, false
  while reads < 64 and readable(job.sock) do
    local from = ffi.new('unsigned char[16]')
    local len = ffi.new('unsigned int[1]', 16)
    local n = tonumber(lib.recvfrom(job.sock, buffer, 2048, 0, from, len))
    reads = reads + 1
    if not n then
      if not UDP_TRANSIENT[last_error()] then break end
    elseif n <= 0 then
      break
    else
      local ok, reply = pcall(json.decode, ffi.string(buffer, n))
      -- No token here: a listing only names the lobby. The token arrives over
      -- TCP when the player actually joins.
      if ok and type(reply) == 'table' and reply.t == 'trinity-lan'
        and type(reply.code) == 'string' and type(reply.host) == 'string'
        and type(reply.fingerprint) == 'string' then
        if job.fingerprint == nil or reply.fingerprint == job.fingerprint then
          -- An answer proves the network is reachable, whatever an earlier
          -- refused sweep round suggested.
          self.send_blocked = false
          self:remember(reply, address_text(from))
          changed = true
        else
          self.foreign_cache = self.foreign_cache or {}
          self.foreign_cache[reply.code] = now()
          if not job.foreign_codes[reply.code] then
            job.foreign_codes[reply.code] = true
            if not job.foreign then job.foreign = true; trace('lan:browse:foreign') end
          end
        end
      end
    end
  end
  if changed or at >= (job.next_report or 0) then
    job.next_report = at + 0.25
    self:browse_report()
  end
end

-- ------------------------------------------------------------------ TCP

function Transport:send_frame(sock, value)
  local ok, text = pcall(json.encode, value)
  if not ok then return false end
  if not write_frame(sock, text) then return false end
  return true
end

-- Guest: ask the directly addressed host for its token and fingerprint.
function Transport:send_lookup(code)
  if not self.host_socket then return false end
  return self:send_frame(self.host_socket, { t = 'trinity-lan-lookup', code = code })
end

function Transport:add_peer(id, sock, name)
  local peer = { id = id, sock = sock, name = name or 'LAN player' }
  self.peers[id] = peer
  return peer
end

-- Host side: a guest connected, tell it which lobby it entered.
function Transport:welcome(peer)
  self:send_frame(peer.sock, { t = 'welcome', host = self.id, code = self.code, name = self.name })
end

function Transport:send(id, tbl)
  if id == self.id then
    self.inbox[#self.inbox + 1] = { from = self.id, msg = tbl }
    return true
  end
  if self.role == 'host' then
    local peer = self.peers[id]
    if not peer then return false end
    if not self:send_frame(peer.sock, { from = self.id, msg = tbl }) then
      self:drop(id)
      return false
    end
    return true
  end
  if not self.host_socket then return false end
  if not self:send_frame(self.host_socket, { from = self.id, to = id, msg = tbl }) then
    close_socket(self.host_socket); self.host_socket = nil
    return false
  end
  return true
end

-- A failed write leaves a partial frame on the stream; close instead of
-- letting the peer parse garbage for the rest of the lobby.
function Transport:drop(id)
  local peer = self.peers[id]
  if not peer then return end
  close_socket(peer.sock)
  self.peers[id] = nil
  self.peer_of[tostring(peer.sock)] = nil
end

function Transport:receive()
  local out = self.inbox
  self.inbox = {}
  self:pump()
  for _, item in ipairs(self.inbox) do out[#out + 1] = item end
  self.inbox = {}
  return out
end

-- Only sockets of this transport. The outbox is shared so close_socket can
-- drop a queued frame, but another instance in the same process must not flush
-- or drop it.
function Transport:owns(sock)
  if not sock then return false end
  if self.host_socket == sock or self.listener == sock or self.udp == sock then return true end
  if self.browse and self.browse.sock == sock then return true end
  for _, peer in pairs(self.peers) do if peer.sock == sock then return true end end
  for _, pending in ipairs(self.pending or {}) do if pending == sock then return true end end
  return false
end

-- Once per frame: finish frames that a full send buffer cut short.
function Transport:flush_outbox()
  for key, entry in pairs(outbox) do
    if self:owns(entry.sock) and not flush_socket(entry.sock) then
      outbox[key] = nil
      local id = self.peer_of[key]
      if id then self:drop(id) else close_socket(entry.sock) end
      if self.host_socket == entry.sock then self.host_socket = nil end
    end
  end
end

function Transport:pump()
  -- `open` only controls admission and discovery answers. Existing peers must
  -- keep talking after the lobby closes for the run (session.lua does that).
  self:poll_browse()
  self:poll_discovery()
  if self.role == 'host' then self:pump_host() else self:pump_guest() end
  self:flush_outbox()
end

function Transport:accept_peers()
  if not self.listener then return end
  local accepted = 0
  while accepted < 8 and readable(self.listener) do
    local sock = lib.accept(self.listener, nil, nil)
    if bad_socket(sock) then break end
    accepted = accepted + 1
    -- Darwin does not inherit O_NONBLOCK across accept(). A refused flag must
    -- not drop the guest: the socket is kept, reads stay poll-guarded and sends
    -- pass MSG_DONTWAIT, so only connect has to stay refused on it.
    if not set_nonblocking(sock) then
      blocking[tostring(sock)] = true
      if not nonblock_reported then nonblock_reported = true;trace('lan:nonblock:off') end
    end
    -- The greeting carries the id; the peer is registered then.
    self.pending = self.pending or {}
    self.pending[#self.pending + 1] = sock
    -- A pre-hello socket that never speaks must not accumulate: every one of
    -- them becomes an open fd and, at the limit, the next socket() fails with
    -- EMFILE - which is exactly the "LAN socket setup failed" this build fixes.
    while #self.pending > PENDING_CAP do
      self:drop_pending(table.remove(self.pending, 1))
    end
  end
end

-- Close a socket that connected but never said hello, and forget everything
-- keyed by it.
function Transport:drop_pending(sock)
  local list = self.pending or {}
  for i = #list, 1, -1 do if tostring(list[i]) == tostring(sock) then table.remove(list, i) end end
  if self.pending_remove then self.pending_remove[tostring(sock)] = nil end
  if self.buffers then self.buffers['pending-' .. tostring(sock)] = nil end
  close_socket(sock)
end

function Transport:take_pending()
  local list = self.pending or {}
  self.pending = {}
  local remove = self.pending_remove or {}
  self.pending_remove = {}
  local keep = {}
  for _, sock in ipairs(list) do
    if not remove[tostring(sock)] then keep[#keep + 1] = sock end
  end
  return keep
end

function Transport:handle_line(source, text)
  local ok, value = pcall(json.decode, text)
  if not ok or type(value) ~= 'table' then return end
  -- Unicast lookup: the guest already knows the host address and only needs
  -- the lobby token/fingerprint that UDP discovery would normally provide.
  if value.t == 'trinity-lan-lookup' and self.role == 'host' then
    if self.advert and value.code == self.advert.code and self.open ~= false then
      self:send_frame(source, { t = 'trinity-lan-info', code = self.advert.code,
        host = self.id, token = self.advert.token,
        fingerprint = self.advert.fingerprint, name = self.name })
    end
    return
  end
  if self.role == 'guest' and self.find and self.find.direct and value.t == 'trinity-lan-info' then
    local job = self.find
    local host, token, fingerprint = value.host, value.token, value.fingerprint
    if value.code ~= job.code or type(host) ~= 'string' or #host ~= 17 or not host:match('^%d+$')
      or type(token) ~= 'string' or #token ~= 32 or not token:match('^%x+$')
      or type(fingerprint) ~= 'string' or #fingerprint ~= 64 or not fingerprint:match('^%x+$') then
      return
    end
    self.find = nil
    self.host_id = host
    if not self:send_frame(self.host_socket, { t = 'hello', id = self.id, name = self.name }) then
      close_socket(self.host_socket); self.host_socket = nil
      job.done(nil, 'LAN handshake failed'); return
    end
    job.done({ host = host, token = token, fingerprint = fingerprint, name = value.name })
    return
  end
  if value.t == 'hello' and type(value.id) == 'string' then
    if self.role == 'host' then
      self.pending_remove = self.pending_remove or {}
      self.pending_remove[tostring(source)] = true
      if self.open == false or self.peers[value.id] then close_socket(source); return end
      local peer = self:add_peer(value.id, source, value.name)
      self.peer_of[tostring(source)] = value.id
      self:welcome(peer)
    end
    return
  end
  if self.role == 'guest' and value.t == 'welcome' then
    self.host_id = value.host or self.host_id
    return
  end
  if self.role == 'host' then
    -- The host never trusts the claimed sender: the socket identifies the guest.
    local sender = self.peer_of[tostring(source)]
    if not sender then return end
    if value.to and value.to ~= self.id then
      local target = self.peers[value.to]
      if target and type(value.msg) == 'table' then
        if not self:send_frame(target.sock, { from = sender, msg = value.msg }) then self:drop(value.to) end
      end
      return
    end
    if type(value.msg) == 'table' then self.inbox[#self.inbox + 1] = { from = sender, msg = value.msg } end
    return
  end
  if type(value.from) == 'string' and type(value.msg) == 'table' then
    self.inbox[#self.inbox + 1] = { from = value.from, msg = value.msg }
  end
end

function Transport:read_socket(sock, source_id, pending_sock)
  local buffer = ffi.new('char[8192]')
  local reads = 0
  -- Bound the per-frame work as well: a group of guests must not starve the
  -- frame. Whatever is left stays in the socket for the next one.
  while reads < 64 and readable(sock) do
    local n = tonumber(lib.recv(sock, buffer, 8192, 0))
    if not n then break end
    if n <= 0 then
      -- An orderly close before the greeting is dead weight: reap it instead
      -- of polling it forever. A would-block error keeps the socket for the
      -- next readable frame.
      if pending_sock and (n == 0 or not would_block(last_error())) then self:drop_pending(sock)
      -- The other game was closed. A dead entry would refuse its next greeting.
      elseif n == 0 and self.role == 'host' then self:drop(source_id)
      elseif n == 0 and sock == self.host_socket then close_socket(sock); self.host_socket = nil end
      break
    end
    reads = reads + 1
    local key = source_id or tostring(sock)
    local pending = (self.buffers[key] or '') .. ffi.string(buffer, n)
    while true do
      local line, rest = pending:match('^([^\n]*)\n(.*)$')
      if not line then break end
      pending = rest
      if #line > 0 then self:handle_line(sock, line) end
    end
    if #pending > 1048576 then pending = '' end
    self.buffers[key] = pending
  end
end

function Transport:pump_guest()
  if self.host_socket then
    self:read_socket(self.host_socket, 'host')
    local peer = self.host_id and self.peers[self.host_id]
    if peer then self:read_socket(peer.sock, self.host_id) end
  end
end

function Transport:pump_host()
  self:accept_peers()
  self.pending = self:take_pending()
  -- Backwards: a reaped socket is removed from this list, which must not skip
  -- the socket that follows it.
  for i = #(self.pending or {}), 1, -1 do
    local sock = self.pending[i]
    if sock then self:read_socket(sock, 'pending-' .. tostring(sock), true) end
  end
  self:answer_queries()
  for id, peer in pairs(self.peers) do
    self:read_socket(peer.sock, id)
  end
end

function Transport:directory_set_open(open)
  self.open = open
end

function Transport:directory_cancel_find()
  if self.find then self:abort_find('LAN search cancelled') end
end

-- True after a sweep round that the kernel refused as a whole: on iOS this
-- means the local-network permission is off, not that no lobby exists.
function Transport:lan_blocked()
  return self.send_blocked == true
end

-- Open lobbies the browser heard but could not list because their fingerprint
-- (game/mod versions) differs from this build.
function Transport:lan_foreign()
  local count, at = 0, now()
  for _, seen in pairs(self.foreign_cache or {}) do
    if at - seen <= BROWSE_TTL then count = count + 1 end
  end
  return count
end

-- Why the last address lookup failed (`no-ifaddrs`, `no-private-ip`,
-- `no-route`) or nil. A phone without Wi-Fi has no subnet to search.
function Transport:lan_reason()
  return self.sweep_reason
end

function Transport:directory_update()
  self:pump()
end

function Transport:directory_close()
  local pending = self.find
  if pending then
    self:close_discovery()
    self.find = nil
    -- Answer it: closing silently would leave a caller waiting forever.
    if pending.done then pending.done(nil, 'LAN search cancelled') end
  end
  self:directory_browse_stop()
  self.browse_cache = {}
  self.send_blocked = false
  self.foreign_cache = {}
  -- The single teardown point also returns the transport to the guest role.
  -- Without this a device that hosted once kept the host branches (send,
  -- pump) for the rest of the session and could never join again.
  self.role = 'guest'
  self.open = true
  self.query_seen = nil
  self.sweep_reason = nil
  for _, sock in ipairs(self.pending or {}) do close_socket(sock) end
  self.pending = {};self.pending_remove = {}
  if self.listener then close_socket(self.listener); self.listener = nil end
  if self.udp then close_socket(self.udp); self.udp = nil end
  for _, peer in pairs(self.peers) do close_socket(peer.sock) end
  self.peers = {}
  self.peer_of = {}
  if self.host_socket then close_socket(self.host_socket); self.host_socket = nil end
  self.advert = nil
end

-- ------------------------------------------------------------- Steam parity

function Transport:friends_in_game()
  local out = {}
  for id, peer in pairs(self.peers) do out[#out + 1] = { id = id, name = peer.name } end
  return out
end

function Transport:is_friend(id)
  return id == self.id or self.peers[id] ~= nil
end

function Transport:friend_name(id)
  local peer = self.peers[id]
  return peer and peer.name or 'LAN player'
end

function Transport:accept(id)
  return true
end

-- A guest needs a new connection once the host's game was restarted.
function Transport:linked()
  return self.host_socket ~= nil and not self.find
end

function Transport:connection_state(id)
  if id == self.id then return 3 end
  return self.peers[id] and 3 or nil
end

function Transport:close(id)
  self:drop(id)
  if id == self.host_id and self.host_socket then close_socket(self.host_socket); self.host_socket = nil end
end

function Transport:invite_dialog(connect)
  return false
end

function Transport:set_connect(connect) end
function Transport:launch_line()
  local parts = {}
  for _, value in ipairs(arg or {}) do parts[#parts + 1] = tostring(value) end
  return table.concat(parts, ' ')
end
function Transport:friend_connect(id) return nil end
function Transport:on_join_requested(handler) end
function Transport:on_session_requested(handler) end

-- ------------------------------------------------------------- module glue

-- Reads lan.json from the mod folder (phone) or the save folder (desktop).
function M.settings()
  local paths = {}
  if TRINITY and TRINITY.mod and TRINITY.mod.path then paths[#paths + 1] = TRINITY.mod.path .. 'lan.json' end
  paths[#paths + 1] = 'Trinity/lan.json'
  for _, path in ipairs(paths) do
    local file = io.open(path, 'rb')
    if file then
      local text = file:read('*a')
      file:close()
      local ok, data = pcall(json.decode, text)
      if ok and type(data) == 'table' then return data end
    end
  end
  return nil
end

-- Phones have no Steam client, so a missing lan.json there must not leave the
-- mod without any transport. Desktop keeps Steam until lan.json opts in.
local function mobile_platform()
  if ffi.os == 'Android' then return true end
  local name = love and love.system and love.system.getOS and love.system.getOS() or ''
  return name == 'iOS' or name == 'Android'
end

local instance
function M.enabled()
  local data = M.settings()
  local mobile = mobile_platform()
  -- An explicit "enabled": false stays a no on every platform; on a phone any
  -- other config (or none) uses LAN, because there is no Steam client there.
  if not data then
    if not mobile then return false end
    data = {}
  elseif data.enabled == false then
    return false
  elseif data.enabled ~= true and not mobile then
    return false
  end
  instance = M.new({ name = data.name, port = data.port, udp_port = data.discovery_port,
                     host = data.host, id = data.id or M.saved_id(), loopback = data.loopback == true })
  return true
end

-- Co-op progress and checkpoints are keyed by the player id, so it has to
-- survive a restart. The save directory is writable on every platform.
function M.saved_id()
  local fs = love and love.filesystem
  local text = fs and fs.read and fs.read('Trinity/lan-id')
  if type(text) == 'string' and #text == 17 and text:match('^%d+$') then return text end
  local id = new_id()
  if fs and fs.write then
    if fs.createDirectory then pcall(fs.createDirectory, 'Trinity') end
    pcall(fs.write, 'Trinity/lan-id', id)
  end
  return id
end

-- The session sees one table. Only these names are forwarded to the live
-- transport; anything else stays nil, exactly like before.
local API = {}
for _, name in ipairs({ 'available', 'failure_code', 'my_id', 'my_name', 'send', 'receive',
  'is_friend', 'friend_name', 'friends_in_game', 'accept', 'close', 'connection_state', 'linked',
  'directory_host', 'directory_find', 'directory_set_open', 'directory_cancel_find',
  'directory_browse', 'directory_browse_stop', 'lan_blocked', 'lan_foreign', 'lan_reason',
  'directory_close', 'directory_update', 'invite_dialog', 'set_connect', 'launch_line',
  'friend_connect', 'on_join_requested', 'on_session_requested' }) do API[name] = true end
for name in pairs(API) do assert(Transport[name], 'LAN facade is missing ' .. name) end
setmetatable(M, { __index = function(_, name)
  if not API[name] then return nil end
  local fn = function(...)
    if not instance then return nil end
    return instance[name](instance, ...)
  end
  rawset(M, name, fn)
  return fn
end })

return M
