-- LAN transport for phones and PCs on the same network.
--
-- The phones have no Steam client, so the Steam P2P transport cannot work
-- there. This module implements the same TRINITY.STEAMNET surface over plain
-- TCP on the local network: the host listens, guests discover the lobby through
-- a UDP broadcast of the six-character code, and every message is relayed
-- through the host when two guests talk to each other.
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
if is_windows then
  ffi.cdef [[
    typedef unsigned long long tr_socket;
    int WSAStartup(unsigned short version, void *data);
    int WSAPoll(void *fds, unsigned long count, int timeout);
    tr_socket socket(int domain, int type, int protocol);
    int ioctlsocket(tr_socket s, long cmd, unsigned long *argp);
    int bind(tr_socket s, const void *name, int len);
    int listen(tr_socket s, int backlog);
    tr_socket accept(tr_socket s, void *name, int *len);
    int connect(tr_socket s, const void *name, int len);
    int send(tr_socket s, const char *buf, int len, int flags);
    int recv(tr_socket s, char *buf, int len, int flags);
    int recvfrom(tr_socket s, char *buf, int len, int flags, void *from, int *fromlen);
    int sendto(tr_socket s, const char *buf, int len, int flags, const void *to, int tolen);
    int setsockopt(tr_socket s, int level, int name, const char *value, int len);
    int closesocket(tr_socket s);
    unsigned short htons(unsigned short value);
    typedef struct { tr_socket fd; short events; short revents; } tr_pollfd;
  ]]
elseif ok_ffi then
  ffi.cdef [[
    typedef int tr_socket;
    tr_socket socket(int domain, int type, int protocol);
    int fcntl(int fd, int cmd, ...);
    int bind(tr_socket s, const void *name, unsigned int len);
    int listen(tr_socket s, int backlog);
    tr_socket accept(tr_socket s, void *name, int *len);
    int connect(tr_socket s, const void *name, unsigned int len);
    long send(tr_socket s, const char *buf, unsigned long len, int flags);
    long recv(tr_socket s, char *buf, unsigned long len, int flags);
    long recvfrom(tr_socket s, char *buf, unsigned long len, int flags, void *from, unsigned int *fromlen);
    long sendto(tr_socket s, const char *buf, unsigned long len, int flags, const void *to, unsigned int tolen);
    int setsockopt(tr_socket s, int level, int name, const void *value, unsigned int len);
    int close(tr_socket s);
    unsigned short htons(unsigned short value);
    int poll(void *fds, unsigned long count, int timeout);
    typedef struct { tr_socket fd; short events; short revents; } tr_pollfd;
  ]]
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
local POLLIN, POLLERR, POLLHUP = 1, 8, 16
local FIONBIO = 0x8004667e
local O_NONBLOCK = is_linux and 0x800 or 0x4
local F_GETFL, F_SETFL = 3, 4
local SOL_SOCKET = is_windows and 0xffff or (is_linux and 1 or 0xffff)
local SO_REUSEADDR = is_windows and 0x0004 or (is_linux and 2 or 0x0004)
local SO_BROADCAST = is_windows and 0x0020 or (is_linux and 6 or 0x0020)
local TCP_PORT, UDP_PORT = 47830, 47831
local DISCOVERY_MS = 3000

local function now()
  if G and G.TIMERS and G.TIMERS.REAL then return G.TIMERS.REAL end
  return os.clock()
end

local function sockaddr(ip, port)
  local addr = ffi.new('unsigned char[16]')
  ffi.cast('unsigned short*', addr)[0] = AF_INET
  ffi.cast('unsigned short*', addr + 2)[0] = lib.htons(port)
  local a, b, c, d = tostring(ip):match('^(%d+)%.(%d+)%.(%d+)%.(%d+)$')
  addr[4], addr[5], addr[6], addr[7] = tonumber(a), tonumber(b), tonumber(c), tonumber(d)
  return addr
end

local function address_text(addr)
  local bytes = ffi.cast('unsigned char*', addr)
  return string.format('%d.%d.%d.%d', bytes[4], bytes[5], bytes[6], bytes[7])
end

local function set_nonblocking(sock)
  if is_windows then
    local flag = ffi.new('unsigned long[1]', 1)
    -- FIONBIO has the high bit set; LuaJIT must see it as a signed 32-bit long.
    return lib.ioctlsocket(sock, bit.tobit(FIONBIO), flag) == 0
  end
  local flags = lib.fcntl(sock, F_GETFL, 0)
  return flags >= 0 and lib.fcntl(sock, F_SETFL, bit.bor(flags, O_NONBLOCK)) == 0
end

local function close_socket(sock)
  if not sock then return end
  if is_windows then lib.closesocket(sock) else lib.close(sock) end
end

local function bad_socket(sock)
  local value = tonumber(sock)
  return value == nil or value < 0 or value == 18446744073709551615
end

local function read_once(sock, buffer, size)
  return tonumber(lib.recv(sock, buffer, size, 0))
end

local function write_frame(sock, text)
  local data = text .. '\n'
  local sent, offset = 0, 0
  while offset < #data do
    local n
    if is_windows then
      n = lib.send(sock, data:sub(offset + 1), #data - offset, 0)
    else
      n = lib.send(sock, data:sub(offset + 1), #data - offset, 0)
    end
    n = tonumber(n)
    if not n or n <= 0 then return false end
    offset = offset + n
  end
  return true
end

local function new_id()
  local random = (love and love.math and love.math.random) or math.random
  local value = tostring(os.time()) .. string.format('%07d', random(0, 9999999))
  if #value < 17 then value = value .. string.rep('0', 17 - #value) end
  return value:sub(1, 17)
end

local Peer = {}
Peer.__index = Peer

local Transport = {}
Transport.__index = Transport
M.kind = 'lan'

function M.new(settings)
  settings = settings or {}
  local self = setmetatable({}, Transport)
  self.settings = settings
  self.kind = 'lan'
  self.name = settings.name or 'TRINITY player'
  self.code = settings.code
  self.id = settings.id or new_id()
  self.role = settings.role or 'guest'
  self.tcp_port = settings.port or TCP_PORT
  self.udp_port = settings.udp_port or (settings.port and settings.port + 1) or UDP_PORT
  self.peers = {}
  self.peer_of = {}
  self.inbox = {}
  self.buffers = {}
  self.open = true
  self.host_ip = settings.host_ip
  self.host_id = settings.host_id
  self.host_token = settings.token
  self.host_fingerprint = settings.fingerprint
  self.find = nil
  self.advert = nil
  self.listener = nil
  self.udp = nil
  self.loopback = settings.loopback == true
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
  local sock = lib.socket(AF_INET, SOCK_DGRAM, 0)
  if bad_socket(sock) then return nil end
  local yes = ffi.new('int[1]', 1)
  lib.setsockopt(sock, SOL_SOCKET, SO_REUSEADDR, ffi.cast('const char*', yes), ffi.sizeof(yes))
  lib.setsockopt(sock, SOL_SOCKET, SO_BROADCAST, ffi.cast('const char*', yes), ffi.sizeof(yes))
  local addr = sockaddr('0.0.0.0', port)
  if lib.bind(sock, addr, 16) ~= 0 then close_socket(sock); return nil end
  set_nonblocking(sock)
  return sock
end

-- Host: answer code queries on the LAN with the address and token of this lobby.
function Transport:directory_host(code, token, fingerprint, done)
  self.role = 'host'
  self.code = code
  self.token = token
  self.fingerprint = fingerprint
  self.listener = lib.socket(AF_INET, SOCK_STREAM, 0)
  if bad_socket(self.listener) then
    done(nil, 'LAN listener unavailable'); return
  end
  local yes = ffi.new('int[1]', 1)
  lib.setsockopt(self.listener, SOL_SOCKET, SO_REUSEADDR, ffi.cast('const char*', yes), ffi.sizeof(yes))
  if lib.bind(self.listener, sockaddr('0.0.0.0', self.tcp_port), 16) ~= 0 then
    close_socket(self.listener); self.listener = nil; done(nil, 'LAN port ' .. self.tcp_port .. ' is busy'); return
  end
  lib.listen(self.listener, 8)
  set_nonblocking(self.listener)
  self.udp = self:start_udp(self.udp_port)
  if not self.udp then
    close_socket(self.listener); self.listener = nil; done(nil, 'LAN discovery port is busy'); return
  end
  self.advert = { t = 'trinity-lan', code = code, host = self.id, token = token,
                  fingerprint = fingerprint, port = self.tcp_port, name = self.name }
  done({ code = code })
end

function Transport:answer_queries()
  if not self.udp or not self.advert or not self.open then return end
  local buffer = ffi.new('char[512]')
  while true do
    local from = ffi.new('unsigned char[16]')
    local len = ffi.new('unsigned int[1]', 16)
    local n = tonumber(lib.recvfrom(self.udp, buffer, 512, 0, from, len))
    if not n or n <= 0 then break end
    local ok, query = pcall(json.decode, ffi.string(buffer, n))
    if ok and type(query) == 'table' and query.t == 'trinity-lan-query' and query.code == self.advert.code then
      local reply = json.encode(self.advert)
      lib.sendto(self.udp, reply, #reply, 0, from, len[0])
    end
  end
end

-- Guest: broadcast the code, connect to the first matching host.
function Transport:directory_find(code, done)
  self.find = { code = code, done = done, at = now(), next_send = 0, sent = 0 }
  if not self.udp then
    self.udp = self:start_udp(0)
    if not self.udp then self.find = nil; done(nil, 'LAN discovery unavailable'); return end
  end
end

function Transport:send_query()
  local job = self.find
  if not job or not self.udp then return end
  local text = json.encode({ t = 'trinity-lan-query', code = job.code })
  local targets = { '127.0.0.1' }
  if not self.loopback then targets[#targets + 1] = '255.255.255.255' end
  for _, ip in ipairs(targets) do
    lib.sendto(self.udp, text, #text, 0, sockaddr(ip, self.udp_port), 16)
  end
  job.next_send = now() + 0.5
  job.sent = job.sent + 1
end

function Transport:poll_discovery()
  local job = self.find
  if not job then return end
  if now() >= job.next_send then self:send_query() end
  local buffer = ffi.new('char[2048]')
  while true do
    local from = ffi.new('unsigned char[16]')
    local len = ffi.new('unsigned int[1]', 16)
    local n = tonumber(lib.recvfrom(self.udp, buffer, 2048, 0, from, len))
    if not n or n <= 0 then break end
    local ok, reply = pcall(json.decode, ffi.string(buffer, n))
    if ok and type(reply) == 'table' and reply.t == 'trinity-lan' and reply.code == job.code then
      local ip = address_text(from)
      self:close_discovery()
      self.find = nil
      if not self:connect(ip, reply.port, reply.host) then
        job.done(nil, 'LAN host did not accept the connection')
      else
        self.host_id, self.host_token, self.host_fingerprint = reply.host, reply.token, reply.fingerprint
        self.short_code = reply.code
        job.done({ host = reply.host, token = reply.token, fingerprint = reply.fingerprint, name = reply.name })
      end
      return
    end
  end
  if now() - job.at > DISCOVERY_MS / 1000 then
    self:close_discovery()
    self.find = nil
    job.done(nil, 'No LAN lobby found for this code')
  end
end

function Transport:close_discovery()
  if self.udp and self.role ~= 'host' then close_socket(self.udp); self.udp = nil end
end

-- ------------------------------------------------------------------ TCP

function Transport:connect(ip, port, host_id)
  local sock = lib.socket(AF_INET, SOCK_STREAM, 0)
  if bad_socket(sock) then return false end
  if lib.connect(sock, sockaddr(ip, port), 16) ~= 0 then close_socket(sock); return false end
  set_nonblocking(sock)
  self.host_ip = ip
  self.host_socket = sock
  self.host_id = host_id or self.host_id
  self:send_frame(sock, { t = 'hello', id = self.id, name = self.name })
  return true
end

function Transport:send_frame(sock, value)
  local ok, text = pcall(json.encode, value)
  if not ok then return false end
  if not write_frame(sock, text) then return false end
  return true
end

function Transport:peer(id)
  return self.peers[id]
end

function Transport:add_peer(id, sock, name)
  local peer = setmetatable({ id = id, sock = sock, name = name or 'LAN player', buffer = '' }, Peer)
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

function Transport:pump()
  -- `open` only controls admission and discovery answers. Existing peers must
  -- keep talking after the lobby closes for the run (session.lua does that).
  self:poll_discovery()
  if self.role == 'host' then self:pump_host() else self:pump_guest() end
end

function Transport:accept_peers()
  if not self.listener then return end
  while true do
    local sock = lib.accept(self.listener, nil, nil)
    if bad_socket(sock) then break end
    set_nonblocking(sock)
    -- The greeting carries the id; the peer is registered then.
    self.pending = self.pending or {}
    self.pending[#self.pending + 1] = sock
  end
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

function Transport:read_socket(sock, source_id)
  local buffer = ffi.new('char[8192]')
  while true do
    local n = read_once(sock, buffer, 8192)
    if not n or n <= 0 then break end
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
  for _, sock in ipairs(self.pending or {}) do self:read_socket(sock, 'pending-' .. tostring(sock)) end
  self:answer_queries()
  for id, peer in pairs(self.peers) do
    self:read_socket(peer.sock, id)
  end
end

function Transport:directory_set_open(open)
  self.open = open
end

function Transport:directory_cancel_find()
  if self.find then
    local done = self.find.done
    self:close_discovery()
    self.find = nil
    done(nil, 'LAN search cancelled')
  end
end

function Transport:directory_update()
  self:pump()
end

function Transport:directory_close()
  if self.find then self:close_discovery(); self.find = nil end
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

local instance
function M.enabled()
  local data = M.settings()
  if not data or data.enabled ~= true then return false end
  instance = M.new({ name = data.name, port = data.port, udp_port = data.discovery_port,
                     id = data.id or M.saved_id(), loopback = data.loopback == true })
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

for _, name in ipairs({ 'available', 'failure_code', 'my_id', 'my_name', 'send', 'receive',
  'is_friend', 'friend_name', 'friends_in_game', 'accept', 'close', 'connection_state',
  'directory_host', 'directory_find', 'directory_set_open', 'directory_cancel_find',
  'directory_close', 'directory_update', 'invite_dialog', 'set_connect', 'launch_line',
  'friend_connect', 'on_join_requested', 'on_session_requested' }) do
  M[name] = function(...)
    if not instance then return nil end
    return instance[name](instance, ...)
  end
end

return M
