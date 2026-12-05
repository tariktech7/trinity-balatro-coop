-- LAN transport: real sockets over loopback, no Balatro required.
-- The host runner is the game's LuaJIT, so FFI sockets are the same ones the
-- phone build uses. JSON comes from the installed Steamodded library.
return function(test)
  local json_path = (os.getenv('APPDATA') or '') .. '/Balatro/Mods/Steamodded/libs/json/json.lua'
  local json_file = io.open(json_path, 'rb')
  if not json_file then
    print('SKIP LAN tests: Steamodded json.lua not found')
    return
  end
  json_file:close()
  local saved = { G = G, love = love, json = package.loaded.json, TRINITY = TRINITY }
  package.loaded.json = assert(loadfile(json_path))()
  local json = package.loaded.json
  G = { TIMERS = { REAL = 0 } }
  love = { math = { random = math.random } }
  local M = assert(loadfile('Trinity/net/lan.lua'))()

  local function pump(...)
    local list = { ... }
    for _ = 1, 60 do
      G.TIMERS.REAL = G.TIMERS.REAL + 0.05
      for _, item in ipairs(list) do item:directory_update() end
    end
  end
  local function wait_for(predicate, ...)
    local list = { ... }
    for _ = 1, 120 do
      G.TIMERS.REAL = G.TIMERS.REAL + 0.05
      for _, item in ipairs(list) do item:directory_update() end
      if predicate() then return true end
    end
    return false
  end
  local function pair(port)
    local host = M.new({ role = 'host', port = port, udp_port = port + 1, loopback = true })
    local hosted
    host:directory_host('ABC123', string.rep('a', 32), 'fp', function(info, err) hosted = info or err end)
    assert(type(hosted) == 'table', tostring(hosted))
    local guest = M.new({ role = 'guest', port = port, udp_port = port + 1, loopback = true })
    local found
    guest:directory_find('ABC123', function(info, err) found = info or err end)
    assert(wait_for(function() return found ~= nil end, host, guest), 'discovery timed out')
    assert(type(found) == 'table', tostring(found))
    pump(host, guest)
    return host, guest
  end
  local function close_all(...)
    for _, item in ipairs({ ... }) do pcall(function() item:directory_close() end) end
  end
  local function recv(item, kind)
    for _, message in ipairs(item:receive()) do
      if message.msg and message.msg.kind == kind then return message end
    end
  end

  test('LAN writes the Darwin sockaddr layout', function()
    local darwin = M._address_bytes('192.168.1.7', 47830, true)
    assert(darwin[1] == 16 and darwin[2] == 2, 'sin_len/sin_family')
    assert(darwin[3] == 0xBA and darwin[4] == 0xD6, 'network-order port')
    assert(darwin[5] == 192 and darwin[8] == 7, 'address bytes')
    local windows = M._address_bytes('10.0.0.2', 47830, false)
    assert(windows[1] == 2 and windows[2] == 0, 'little-endian family')
    assert(windows[3] == 0xBA and windows[4] == 0xD6, 'network-order port')
  end)

  test('LAN guest finds the host by its six-character code', function()
    local host, guest = pair(49300)
    assert(host:is_friend(guest:my_id()))
    assert(guest:my_id():match('^%d+$') and #guest:my_id() == 17)
    close_all(host, guest)
  end)

  test('LAN delivers messages in both directions', function()
    local host, guest = pair(49310)
    local gid = guest:my_id()
    assert(host:send(gid, { kind = 'state' }))
    assert(wait_for(function() return recv(guest, 'state') ~= nil end, guest, host), 'host message lost')
    assert(guest:send(host:my_id(), { kind = 'join' }))
    assert(wait_for(function() return recv(host, 'join') ~= nil end, host, guest), 'guest message lost')
    close_all(host, guest)
  end)

  test('LAN relays a guest message to another guest through the host', function()
    local host, first = pair(49320)
    local second = M.new({ role = 'guest', port = 49320, udp_port = 49321, loopback = true })
    local found
    second:directory_find('ABC123', function(info, err) found = info or err end)
    assert(wait_for(function() return found ~= nil end, host, second), 'second discovery timed out')
    assert(type(found) == 'table', tostring(found))
    pump(host, second)
    assert(second:send(first:my_id(), { kind = 'relay', value = 7 }))
    local relayed
    assert(wait_for(function() relayed = recv(first, 'relay') or relayed; return relayed ~= nil end, host, first), 'relay lost')
    assert(relayed.from == second:my_id() and relayed.msg.value == 7)
    close_all(host, first, second)
  end)

  test('LAN joins a host by configured IP without UDP discovery', function()
    local token, fingerprint = string.rep('c', 32), string.rep('d', 64)
    local host = M.new({ role = 'host', port = 49370, udp_port = 49371, loopback = true })
    local hosted
    host:directory_host('ABC123', token, fingerprint, function(info, err) hosted = info or err end)
    assert(type(hosted) == 'table', tostring(hosted))
    local guest = M.new({ role = 'guest', port = 49370, udp_port = 49371, loopback = true,
                          host = '127.0.0.1' })
    local found
    guest:directory_find('ABC123', function(info, err) found = info or err end)
    assert(wait_for(function() return found ~= nil end, host, guest), 'unicast join timed out')
    assert(type(found) == 'table', tostring(found))
    assert(found.host == host:my_id() and found.token == token and found.fingerprint == fingerprint)
    pump(host, guest)
    assert(host:is_friend(guest:my_id()))
    assert(guest:send(host:my_id(), { kind = 'unicast' }))
    assert(wait_for(function() return recv(host, 'unicast') ~= nil end, host, guest), 'unicast message lost')
    close_all(host, guest)
  end)

  test('LAN reports an unknown code instead of hanging', function()
    local host = M.new({ role = 'host', port = 49330, udp_port = 49331, loopback = true })
    host:directory_host('ABCDEF', string.rep('b', 32), 'fp', function() end)
    local guest = M.new({ role = 'guest', port = 49330, udp_port = 49331, loopback = true })
    local found
    guest:directory_find('ZZZZZZ', function(info, err) found = err or info end)
    assert(wait_for(function() return found ~= nil end, host, guest), 'no timeout')
    assert(type(found) == 'string' and found:lower():find('no lan lobby'), tostring(found))
    close_all(host, guest)
  end)

  test('LAN rejects a duplicate player id', function()
    local host, first = pair(49350)
    local second = M.new({ role = 'guest', port = 49350, udp_port = 49351, loopback = true, id = first:my_id() })
    local found
    second:directory_find('ABC123', function(info, err) found = info or err end)
    assert(wait_for(function() return found ~= nil end, host, second), 'discovery timed out')
    pump(host, second)
    assert(host:is_friend(first:my_id()))
    assert(host:send(first:my_id(), { kind = 'still-here' }))
    assert(wait_for(function() return recv(first, 'still-here') ~= nil end, host, first), 'first guest lost its session')
    close_all(host, first, second)
  end)

  test('LAN keeps the session alive after the lobby closes', function()
    local host, guest = pair(49360)
    host:directory_set_open(false)
    assert(host:send(guest:my_id(), { kind = 'still-open' }))
    assert(wait_for(function() return recv(guest, 'still-open') ~= nil end, host, guest), 'host message stopped')
    assert(guest:send(host:my_id(), { kind = 'still-open-back' }))
    assert(wait_for(function() return recv(host, 'still-open-back') ~= nil end, host, guest), 'guest message stopped')
    close_all(host, guest)
  end)

  test('LAN hides a closed lobby from new guests', function()
    local host, guest = pair(49340)
    host:directory_set_open(false)
    local late = M.new({ role = 'guest', port = 49340, udp_port = 49341, loopback = true })
    local found
    late:directory_find('ABC123', function(info, err) found = err or info end)
    assert(wait_for(function() return found ~= nil end, host, late), 'no answer')
    assert(type(found) == 'string', 'closed lobby was offered')
    close_all(host, guest, late)
  end)

  test('LAN listener is non-blocking so the frame loop cannot stall', function()
    local host = M.new({ role = 'host', port = 49380, udp_port = 49381, loopback = true })
    host:directory_host('STALL1', string.rep('f', 32), 'fp', function() end)
    assert(host.listener, 'listener missing')
    assert(M._set_nonblocking(host.listener) == true, 'listener stayed blocking')
    local started = os.clock()
    host:accept_peers()
    assert(os.clock() - started < 1, 'accept() blocked the update loop')
    host:directory_close()
  end)

  test('LAN declares the variadic socket flags variadically', function()
    -- On arm64 Darwin a variadic callee reads unnamed arguments from the stack.
    -- A fixed three-argument ioctl declaration therefore never delivered the
    -- FIONBIO pointer: the flag stayed off and the phone reported "LAN socket
    -- setup failed". Both calls must stay variadic and the flags must be cdata
    -- (a plain Lua number would travel as a double).
    local handle = assert(io.open('Trinity/net/lan.lua', 'rb'))
    local source = handle:read('*a')
    handle:close()
    assert(source:find('int ioctl(int fd, unsigned long request, ...)', 1, true),
      'ioctl is not declared variadic')
    assert(not source:find('unsigned long request, void *arg', 1, true),
      'fixed ioctl declaration returned')
    assert(source:find("ffi.new('int[1]'", 1, true) and source:find("ffi.new('int', O_NONBLOCK)", 1, true),
      'socket flags are not cdata')
    assert(source:find('lib.ioctl', 1, true) and source:find('FIONBIO', 1, true),
      'ioctl(FIONBIO) setup missing')
    assert(source:find('open_socket', 1, true), 'no single socket factory')
  end)

  test('LAN opens and accepts even when the non-blocking flag is refused', function()
    M._simulate_blocking(true)
    local host = M.new({ role = 'host', port = 49460, udp_port = 49461, loopback = true })
    local opened
    host:directory_host('BLOCK1', string.rep('d', 32), string.rep('e', 64), function(info) opened = info end)
    local listener_ok = host.listener ~= nil
    -- The idle listener must never reach accept(): the poll guard refuses it.
    if listener_ok then host:accept_peers() end
    M._simulate_blocking(false)
    assert(opened and opened.code == 'BLOCK1' and listener_ok, 'lobby refused when the flag failed')
    local guest = M.new({ role = 'guest', port = 49460, udp_port = 49461, loopback = true, host = '127.0.0.1' })
    local found
    guest:directory_find('BLOCK1', function(info, err) found = info or err end)
    -- Accept while the flag is still refused: the accepted socket must be kept
    -- and served through the poll guard instead of being dropped.
    M._simulate_blocking(true)
    local accepted = wait_for(function() return next(host.peers) ~= nil end, host, guest)
    M._simulate_blocking(false)
    host:directory_close(); guest:directory_close()
    assert(accepted, 'poll-guarded accept did not admit the guest')
    assert(type(found) == 'table', 'direct join did not finish: ' .. tostring(found))
  end)

  test('LAN pins the platform socket constants', function()
    assert(type(M._net) == 'table', 'platform table missing')
    if M._net.linux then
      assert(M._net.fionbio == 0x5421, 'Linux FIONBIO')
      assert(M._net.connect_done == 106, 'Linux EISCONN')
    else
      assert(M._net.fionbio == 0x8004667e, 'Darwin/Windows FIONBIO')
      assert(M._net.connect_done == (M._net.windows and 10056 or 56), 'EISCONN')
    end
  end)

  test('LAN direct join returns immediately while the host is unreachable', function()
    -- TEST-NET-1 is never routed: a blocking connect() here would stall the
    -- game loop for seconds, which is the same freeze class as Create Lobby.
    local guest = M.new({ role = 'guest', port = 49390, udp_port = 49391, loopback = true, host = '192.0.2.1' })
    local found
    local started = os.clock()
    guest:directory_find('ABC123', function(info, err) found = info or err end)
    assert(os.clock() - started < 0.5, 'directory_find blocked inside connect()')
    assert(wait_for(function() return found ~= nil end, guest), 'pending connect was never finished')
    assert(type(found) == 'string', tostring(found))
    guest:directory_close()
  end)

  test('LAN answers an abandoned search instead of leaking it', function()
    local guest = M.new({ role = 'guest', port = 49397, udp_port = 49398, loopback = true, host = '192.0.2.1' })
    local first
    guest:directory_find('ABC123', function(info, err) first = err or info end)
    guest:directory_find('ABC124', function() end)
    assert(type(first) == 'string', 'first search was dropped silently')
    guest:directory_close()
  end)

  test('LAN recognises an already connected socket on the connect retry', function()
    local host = M.new({ role = 'host', port = 49395, udp_port = 49396, loopback = true })
    host:directory_host('CONN01', string.rep('9', 32), 'fp', function() end)
    local first, again = M._probe_connect('127.0.0.1', 49395)
    host:directory_close()
    assert(first == 'connected', 'non-blocking connect: ' .. tostring(first))
    assert(again == 'connected', 'retry on an established socket: ' .. tostring(again))
  end)

  test('LAN queues a frame that does not fit the send buffer', function()
    -- A non-blocking send takes only part of a large frame. Treating the rest
    -- as a broken peer would disconnect the guest mid-run.
    local host, guest = pair(49400)
    local payload = string.rep('x', 200000)
    assert(host:send(guest:my_id(), { kind = 'bulk', value = payload }), 'bulk frame was refused')
    local got
    assert(wait_for(function() got = recv(guest, 'bulk') or got; return got ~= nil end, host, guest), 'bulk frame lost')
    assert(type(got.msg.value) == 'string' and #got.msg.value == 200000, 'bulk frame truncated')
    close_all(host, guest)
  end)

  test('LAN waits for kernel readiness before accept', function()
    local host = M.new({ role = 'host', port = 49405, udp_port = 49406, loopback = true })
    host:directory_host('READY1', string.rep('a', 32), 'fp', function() end)
    assert(M._readable(host.listener) == false, 'idle listener reported readable')
    local guest = M.new({ role = 'guest', port = 49405, udp_port = 49406, loopback = true, host = '127.0.0.1' })
    guest:directory_find('READY1', function() end)
    local ready = false
    for _ = 1, 500 do if M._readable(host.listener) then ready = true; break end end
    guest:directory_close(); host:directory_close()
    assert(ready, 'pending connection was not reported ready')
  end)

  test('LAN reaps a pre-hello socket that disconnects', function()
    local host = M.new({ role = 'host', port = 49490, udp_port = 49491, loopback = true })
    host:directory_host('REAP1', string.rep('a', 32), string.rep('b', 64), function() end)
    local state = M._probe_connect('127.0.0.1', 49490)
    assert(state == 'connected', tostring(state))
    for _ = 1, 8 do host:directory_update() end
    assert((host.pending and #host.pending or 0) == 0, 'closed pre-hello socket was kept')
    host:directory_close()
  end)

  test('LAN caps pre-hello sockets instead of leaking them', function()
    local host = M.new({ role = 'host', port = 49495, udp_port = 49496, loopback = true })
    host:directory_host('CAP01', string.rep('a', 32), string.rep('b', 64), function() end)
    for _ = 1, 20 do
      local state = M._probe_connect('127.0.0.1', 49495, true)
      assert(state == 'connected', tostring(state))
      host:directory_update()
    end
    local kept = host.pending and #host.pending or 0
    assert(kept <= 16, 'pending grew past the cap: ' .. kept)
    -- directory_close owns the remaining sockets; evicted ones are already closed.
    host:directory_close()
  end)

  test('LAN sweeps its own subnet without ever sending a broadcast', function()
    local targets = M._sweep_targets('192.168.1.7', '255.255.255.0')
    assert(#targets == 253, 'unexpected sweep size: ' .. #targets)
    local seen = {}
    for _, target in ipairs(targets) do
      seen[target] = true
      assert(target ~= '192.168.1.0' and target ~= '192.168.1.255', 'network address in sweep')
      assert(target:match('^192%.168%.1%.%d+$'), 'foreign address in sweep: ' .. target)
    end
    assert(not seen['192.168.1.7'], 'the device swept itself')
    assert(seen['192.168.1.1'] and seen['192.168.1.254'], 'host range incomplete')
    -- A public address is never swept: the code must not reach strangers.
    assert(#M._sweep_targets('8.8.8.8', '255.255.255.0') == 0, 'public range swept')
    -- A wide subnet is narrowed to the /24 of the device.
    local wide = M._sweep_targets('10.4.9.7', '255.255.0.0')
    assert(#wide == 253 and wide[1]:match('^10%.4%.9%.'), 'wide subnet was not narrowed')
    -- A /30 keeps exactly the two addresses that can hold a peer.
    local small = M._sweep_targets('192.168.1.7', '255.255.255.252')
    assert(#small == 2 and small[1] == '192.168.1.5' and small[2] == '192.168.1.6', 'wrong /30 sweep')
    local ip, mask = M._local_ipv4()
    assert(ip == nil or (ip:match('^%d+%.%d+%.%d+%.%d+$') and mask ~= nil), 'local address lookup is broken')
  end)

  test('LAN finds a host through the unicast sweep without any broadcast', function()
    local host = M.new({ role = 'host', port = 49700, udp_port = 49701, loopback = true })
    local hosted
    host:directory_host('SWEEP1', string.rep('a', 32), string.rep('b', 64), function(info) hosted = info end)
    assert(type(hosted) == 'table', tostring(hosted))
    local saved = M._sweep_targets
    M._sweep_targets = function() return { '127.0.0.1' } end
    M._simulate_no_broadcast(true)
    -- No loopback mode and no broadcast: the sweep is the only sender left.
    local guest = M.new({ role = 'guest', port = 49700, udp_port = 49701,
                          local_ip = '127.0.0.1', local_mask = '255.255.255.0' })
    local found
    guest:directory_find('SWEEP1', function(info, err) found = info or err end)
    local ok = wait_for(function() return found ~= nil end, host, guest)
    M._sweep_targets = saved
    M._simulate_no_broadcast(false)
    host:directory_close(); guest:directory_close()
    assert(ok, 'sweep discovery timed out')
    assert(type(found) == 'table', 'sweep discovery failed: ' .. tostring(found))
  end)

  test('LAN reports a sweep miss as no lobby, never as discovery unavailable', function()
    local saved = M._sweep_targets
    M._sweep_targets = function() return {} end
    M._simulate_no_broadcast(true)
    local guest = M.new({ role = 'guest', port = 49710, udp_port = 49711,
                          local_ip = '127.0.0.1', local_mask = '255.255.255.0' })
    local found
    guest:directory_find('MISS01', function(info, err) found = err or info end)
    local ok = wait_for(function() return found ~= nil end, guest)
    M._sweep_targets = saved
    M._simulate_no_broadcast(false)
    guest:directory_close()
    assert(ok and type(found) == 'string', tostring(found))
    assert(found:lower():find('no lan lobby'), 'unexpected error: ' .. tostring(found))
  end)

  test('LAN re-resolves its own address for every search', function()
    -- M.enabled() builds the transport once per process, so a cached /24 would
    -- survive a switch from cellular to Wi-Fi and every later search would sweep
    -- the old subnet. A caller-supplied address has to stay.
    local fixed = M.new({ role = 'guest', port = 49720, udp_port = 49721, local_ip = '127.0.0.1' })
    fixed:directory_find('KEEP01', function() end)
    assert(fixed.local_ip == '127.0.0.1', 'caller-supplied address was dropped')
    fixed:directory_close()
    local mobile = M.new({ role = 'guest', port = 49722, udp_port = 49723 })
    mobile.local_ip, mobile.local_mask = '10.9.9.9', '255.255.255.0'
    mobile:directory_find('MOVE01', function() end)
    assert(mobile.local_ip == nil, 'a stale address survived a new search')
    mobile:directory_close()
  end)

  test('LAN retries one phone search instead of failing behind the prompt', function()
    local saved = M._sweep_targets
    M._sweep_targets = function() return {} end
    M._simulate_no_broadcast(true)
    M._simulate_ios(true)
    local guest = M.new({ role = 'guest', port = 49730, udp_port = 49731,
                          local_ip = '127.0.0.1', local_mask = '255.255.255.0' })
    local found
    guest:directory_find('SLOW01', function(info, err) found = err or info end)
    local alive_after_first_window = false
    for _ = 1, 400 do
      G.TIMERS.REAL = G.TIMERS.REAL + 0.05
      guest:directory_update()
      if G.TIMERS.REAL > 9 and found == nil then alive_after_first_window = true end
      if found ~= nil then break end
    end
    M._simulate_ios(false)
    M._sweep_targets = saved
    M._simulate_no_broadcast(false)
    guest:directory_close()
    assert(alive_after_first_window, 'the phone search failed inside the first window')
    assert(type(found) == 'string' and found:lower():find('no lan lobby'), tostring(found))
  end)

  test('LAN no longer disables discovery on iOS', function()
    -- The old early return reported "LAN discovery unavailable" to every
    -- phone before it tried anything, which is the reported join failure.
    local handle = assert(io.open('Trinity/net/lan.lua', 'rb'))
    local source = handle:read('*a')
    handle:close()
    assert(not source:find('if is_ios then return nil end', 1, true), 'iOS still disables UDP')
    assert(source:find('if not is_ios then', 1, true), 'the broadcast option is not platform-gated')
    assert(source:find('_sweep_targets', 1, true), 'no unicast sweep')
    assert(source:find("trace('lan:udp:no-bind')", 1, true), 'a failed UDP bind is not traced')
    -- The local-network prompt needs longer than a desktop search window.
    assert(source:find('DISCOVERY_S, IOS_DISCOVERY_S = 3, 8', 1, true), 'the iOS search window is not extended')
    assert(source:find("trace('lan:sweep:retry')", 1, true), 'no retry after the prompt')
    assert(source:find("'lan:sweep:' .. tostring(reason)", 1, true), 'a failed address lookup is not traced with its reason')
  end)

  test('LAN browser lists an open lobby without any code', function()
    local host = M.new({ role = 'host', port = 49800, udp_port = 49801, loopback = true, name = 'Anna' })
    host:directory_host('BRW001', string.rep('a', 32), 'fp', function() end)
    local guest = M.new({ role = 'guest', port = 49800, udp_port = 49801, loopback = true })
    local list, finished, reason
    assert(guest:directory_browse('fp', function(items, done, why) list, finished, reason = items, done, why end))
    assert(wait_for(function() return list ~= nil and #list > 0 end, host, guest),
      'browser found no lobby: ' .. tostring(reason))
    assert(#list == 1 and list[1].code == 'BRW001' and list[1].name == 'Anna', 'wrong entry')
    assert(list[1].host == host:my_id() and list[1].ip == '127.0.0.1' and list[1].port == 49800, 'wrong address')
    -- The listing names the lobby but must not hand out the join token to every
    -- device in the network.
    assert(list[1].token == nil, 'the listing exposed the join token')
    guest:directory_close(); host:directory_close()
  end)

  test('LAN joins a browsed lobby from the cache without another search', function()
    local fingerprint = string.rep('c', 64)
    local host = M.new({ role = 'host', port = 49810, udp_port = 49811, loopback = true, name = 'Ben' })
    host:directory_host('BRW002', string.rep('b', 32), fingerprint, function() end)
    local guest = M.new({ role = 'guest', port = 49810, udp_port = 49811, loopback = true })
    local list
    guest:directory_browse(fingerprint, function(items) list = items end)
    assert(wait_for(function() return list and #list > 0 end, host, guest), 'browser found no lobby')
    guest:directory_browse_stop()
    local found
    guest:directory_find('BRW002', function(info, err) found = info or err end)
    assert(guest.udp == nil, 'the cached join opened another discovery socket')
    assert(wait_for(function() return found ~= nil end, host, guest), 'cached join timed out')
    assert(type(found) == 'table' and found.host == host:my_id(), tostring(found))
    -- The token comes from the TCP lookup, not from the listing.
    assert(found.token == string.rep('b', 32), 'the cached join did not fetch the token')
    assert(guest:send(host:my_id(), { kind = 'cached' }))
    assert(wait_for(function() return recv(host, 'cached') ~= nil end, host, guest), 'cached join never connected')
    guest:directory_close(); host:directory_close()
  end)

  test('LAN browser keeps lobbies of another build out of the list', function()
    local host = M.new({ role = 'host', port = 49820, udp_port = 49821, loopback = true })
    host:directory_host('BRW003', string.rep('d', 32), string.rep('e', 64), function() end)
    local guest = M.new({ role = 'guest', port = 49820, udp_port = 49821, loopback = true })
    local list
    guest:directory_browse(string.rep('f', 64), function(items) list = items end)
    assert(wait_for(function() return guest.browse and guest.browse.foreign end, host, guest),
      'a lobby of another build was never noticed')
    assert(list == nil or #list == 0, 'a lobby of another build was listed')
    assert(guest:lan_foreign() == 1, 'the foreign lobby was not counted')
    guest:directory_close(); host:directory_close()
  end)

  test('LAN browser hides a lobby that is already playing', function()
    local host = M.new({ role = 'host', port = 49830, udp_port = 49831, loopback = true })
    host:directory_host('BRW004', string.rep('a', 32), 'fp', function() end)
    host:directory_set_open(false)
    local guest = M.new({ role = 'guest', port = 49830, udp_port = 49831, loopback = true })
    local list
    guest:directory_browse('fp', function(items) list = items end)
    for _ = 1, 40 do
      G.TIMERS.REAL = G.TIMERS.REAL + 0.05
      host:directory_update(); guest:directory_update()
    end
    assert(list == nil or #list == 0, 'a closed lobby was offered')
    guest:directory_close(); host:directory_close()
  end)

  test('LAN browser closes its socket when it stops', function()
    local guest = M.new({ role = 'guest', port = 49840, udp_port = 49841, loopback = true })
    assert(guest:directory_browse('fp', function() end))
    local sock = guest.browse.sock
    assert(guest:owns(sock), 'the browse socket is not owned by the transport')
    guest:directory_browse_stop()
    assert(guest.browse == nil and not guest:owns(sock), 'the browse socket survived the stop')
    guest:directory_close()
  end)

  test('LAN is the transport by default on a phone without lan.json', function()
    -- A phone has no Steam client at all: requiring a config file there would
    -- leave Host and Join on a transport that cannot work.
    local savedT, savedLove = TRINITY, love
    TRINITY = { mod = { path = 'missing-folder/' } }
    love = { math = { random = math.random }, system = { getOS = function() return 'iOS' end },
             filesystem = { read = function() return nil end } }
    assert(not M.settings(), 'the fixture found a lan.json')
    assert(M.enabled(), 'a phone without a config had no transport')
    love.system.getOS = function() return 'Windows' end
    assert(not M.enabled(), 'desktop lost its opt-in')
    -- An explicit opt-out stays a no on a phone too.
    love.system.getOS = function() return 'iOS' end
    local file = assert(io.open('lan.json', 'wb')); file:write('{"enabled":false}'); file:close()
    TRINITY = { mod = { path = '' } }
    assert(not M.enabled(), 'an explicit opt-out was ignored on a phone')
    os.remove('lan.json')
    love = savedLove
    TRINITY = savedT
  end)

  test('LAN reports a network reason change while the list stays empty', function()
    local guest = M.new({ role = 'guest', port = 49880, udp_port = 49881, loopback = true })
    local calls = 0
    assert(guest:directory_browse('fp', function() calls = calls + 1 end))
    guest:browse_report()
    local first = calls
    assert(first >= 1, 'the first report did not run')
    guest:browse_report()
    assert(calls == first, 'an unchanged report rebuilt the menu')
    guest.sweep_reason = 'no-private-ip'
    guest:browse_report()
    assert(calls == first + 1, 'a changed reason never reached the menu')
    guest:directory_close()
  end)

  test('LAN leaves the host role on teardown, so a later join works', function()
    -- Hosting used to leave the transport in the host role after Leave: a phone
    -- that hosted once sent its join through the host branch and timed out.
    local was_host = M.new({ role = 'host', port = 49870, udp_port = 49871, loopback = true })
    was_host:directory_host('RST001', string.rep('a', 32), 'fp', function() end)
    was_host:directory_close()
    assert(was_host.role ~= 'host', 'the transport stayed a host after teardown')
    local host = M.new({ role = 'host', port = 49870, udp_port = 49871, loopback = true })
    host:directory_host('RST002', string.rep('b', 32), 'fp', function() end)
    local found
    was_host:directory_find('RST002', function(info, err) found = info or err end)
    assert(wait_for(function() return found ~= nil end, host, was_host), 'rejoin discovery failed')
    assert(type(found) == 'table', tostring(found))
    pump(host, was_host)
    assert(was_host:send(host:my_id(), { kind = 'rejoin' }), 'guest send still took the host branch')
    assert(wait_for(function() return recv(host, 'rejoin') ~= nil end, host, was_host), 'rejoin message lost')
    was_host:directory_close(); host:directory_close()
  end)

  test('LAN restarts the coded search when a cached lobby vanished', function()
    -- A cached advert must not turn a dead host into the lan.json error message.
    local guest = M.new({ role = 'guest', port = 49860, udp_port = 49861, loopback = true })
    guest.browse_cache['GONE01'] = { code = 'GONE01', host = '12345678901234567',
      token = string.rep('a', 32), fingerprint = 'fp', name = 'Gone',
      ip = '192.0.2.1', port = 49860, at = G.TIMERS.REAL }
    local found, calls = nil, 0
    guest:directory_find('GONE01', function(info, err) calls = calls + 1; found = err or info end)
    -- Either the connect fails at once (cache dropped, normal search) or it is
    -- pending (marked). Both must end in the coded search, not the host message.
    assert(guest.find and (guest.find.from_browse or guest.browse_cache['GONE01'] == nil),
      'the cached join was neither marked nor dropped')
    for _ = 1, 200 do
      G.TIMERS.REAL = G.TIMERS.REAL + 0.05
      guest:directory_update()
      if found ~= nil then break end
    end
    assert(type(found) == 'string', tostring(found))
    assert(calls == 1, 'the search answered ' .. calls .. ' times')
    assert(found:lower():find('no lan lobby'), 'wrong message after a stale cache entry: ' .. tostring(found))
    assert(guest.browse_cache['GONE01'] == nil, 'the stale entry was kept')
    guest:directory_close()
  end)

  test('the LAN browser is wired into the module facade', function()
    local handle = assert(io.open('Trinity/net/lan.lua', 'rb'))
    local source = handle:read('*a')
    handle:close()
    assert(source:find('trinity-lan-discover', 1, true), 'no code-less discover query')
    assert(source:find("'directory_browse'", 1, true) and source:find("'directory_browse_stop'", 1, true),
      'browse is not exported')
    assert(source:find("'lan_blocked'", 1, true), 'the blocked-network flag is not exported')
    assert(source:find("'lan_foreign'", 1, true), 'the foreign-lobby count is not exported')
    assert(source:find("trace('lan:sweep:blocked:'", 1, true), 'a refused sweep round is not traced')
    assert(source:find("trace('lan:host:query')", 1, true), 'a received query is not traced')
  end)

  test('the module facade drives the transport the game uses', function()
    local savedT = TRINITY
    TRINITY = { mod = { path = '' } }
    local config = json.encode({ enabled = true, name = 'Facade', port = 49370, discovery_port = 49371,
                                 loopback = true, id = '12345678901234567' })
    local file = assert(io.open('lan.json', 'wb')); file:write(config); file:close()
    local ok, err = pcall(function()
      assert(M.enabled())
      assert(M.kind == 'lan' and M.available())
      assert(M.my_id() == '12345678901234567')
      assert(M.unknown_name == nil)
      local hosted
      M.directory_host('FACADE', string.rep('c', 32), 'fp', function(info, reason) hosted = info or reason end)
      assert(type(hosted) == 'table', tostring(hosted))
      local guest = M.new({ role = 'guest', port = 49370, udp_port = 49371, loopback = true })
      local found
      guest:directory_find('FACADE', function(info, reason) found = info or reason end)
      assert(wait_for(function() return found ~= nil end, guest, M), 'discovery timed out')
      assert(type(found) == 'table', tostring(found))
      pump(M, guest)
      assert(M.send(guest:my_id(), { kind = 'facade' }))
      assert(wait_for(function() return recv(guest, 'facade') ~= nil end, guest), 'facade send failed')
      assert(guest:send(M.my_id(), { kind = 'facade-back' }))
      local back
      assert(wait_for(function() back = recv(M, 'facade-back') or back; return back ~= nil end, guest, M), 'facade receive failed')
      M.directory_close()
    end)
    os.remove('lan.json')
    TRINITY = savedT
    assert(ok, err)
  end)

  package.loaded.json = saved.json
  G, love, TRINITY = saved.G, saved.love, saved.TRINITY
end
