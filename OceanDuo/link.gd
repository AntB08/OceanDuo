extends RefCounted

# One Steam inbox or TCP listener per world. Slot 0 always belongs to the host.
signal received(slot: int, packet: Array)
signal joined(slot: int)
signal dropped(slot: int, reason: String)

const PROTOCOL = "OD/2.0-5P"
var wire_id = PROTOCOL
const CHANNEL = 19
const MAX_BYTES = 110000
const IDLE_MS = 24000
const MAX_GUESTS = 4

class Peer:
	var slot = 0
	var friend = 0
	var socket: StreamPeerTCP
	var stream: PacketPeerStream
	var ready = false
	var ticket = ""
	var challenge = ""
	var profile = ""
	var rx = 0
	var tx = 0
	var last_rx = 0
	var issue = ""

var steam
var peers = {}
var allowed = {}
var host = false
var busy = false
var local_id = 0
var live: bool:
	get:
		for p in peers.values():
			if p.ready:
				return true
		return false
var listener: TCPServer
var lan_key = PackedByteArray()
var endpoint = ""
var hello_at = 0
var nonce = ""
var crypto = Crypto.new()
var lan_profile = ""

func setup() -> void:
	wire_id += "/"+str(ProjectSettings.get_setting("application/config/version",""))
	if not SteamBridge.ready_ok:
		return
	steam = Engine.get_singleton("Steam")
	if steam == null or not steam.has_method("sendMessageToUser") or not steam.has_signal("network_messages_session_request") or not steam.has_signal("network_messages_session_failed"):
		steam = null
		return
	steam.connect("network_messages_session_request",_accept_steam)
	steam.connect("network_messages_session_failed",_steam_failure)

func ids() -> Array:
	var result = []
	for p in peers.values():
		if p.ready:
			result.append(p.slot)
	result.sort()
	return result

func label(slot: int) -> String:
	var id = steam.getSteamID() if steam != null and not allowed.is_empty() else 0
	if slot != local_id and peers.has(slot):
		id = peers[slot].friend
	var nick = str(steam.getFriendPersonaName(id)) if id > 0 else ""
	nick = nick.replace("\n"," ").replace("\r"," ").strip_edges().left(24)
	return nick if not nick.is_empty() else ("Host" if slot==0 else "Guest %d" % slot)

func _create(slot: int, friend_id: int = 0):
	var p = Peer.new()
	p.slot = slot
	p.friend = friend_id
	p.last_rx = Time.get_ticks_msec()
	if friend_id:
		p.profile = ("steam/"+str(friend_id)).sha256_text()
	peers[slot] = p
	return p

func _accept_steam(id: int) -> void:
	if busy and allowed.has(id):
		steam.acceptSessionWithUser(id)

func _steam_failure(_why, id, _state, _msg) -> void:
	if busy and allowed.has(id) and peers.has(allowed[id]):
		peers[allowed[id]].issue = "Steam dropped the connection"

func start_steam(server: bool, players: Array) -> String:
	if steam == null or players.is_empty() or players.size() > MAX_GUESTS or (not server and players.size()!=1):
		return "Pick a host, or up to four Steam friends"
	var friends = {}
	for idx in steam.getFriendCount(4):
		friends[steam.getFriendByIndex(idx,4)] = true
	var invitees = {}
	for id in players:
		if not id is int or id <= 0 or id == steam.getSteamID() or not friends.has(id) or invitees.has(id):
			return "Pick different friends from your Steam list"
		invitees[id] = invitees.size()+1 if server else 0
	stop()
	allowed = invitees
	_begin(server)
	steam.initRelayNetworkAccess()
	for id in allowed:
		if server:
			steam.acceptSessionWithUser(id)
		else:
			_create(0,id)
	return ""

func start_host(address: String) -> String:
	stop()
	if not address.is_valid_ip_address() or ":" in address or address=="0.0.0.0":
		return "Pick a local IPv4 address"
	listener = TCPServer.new()
	if listener.listen(0,address)!=OK:
		listener = null
		return "Could not open TCP on this address"
	lan_key = crypto.generate_random_bytes(16)
	endpoint = address+":"+str(listener.get_local_port())+"/"+lan_key.hex_encode()
	_begin(true)
	return ""

func _profile() -> String:
	# A random, installation-local ID. No Windows user name or IP in the save.
	var path = "user://OceanDuo/lan-player"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://OceanDuo"))
	if FileAccess.file_exists(path):
		var value = FileAccess.get_file_as_string(path).strip_edges()
		if value.length()==32 and value.is_valid_hex_number(false):
			return value
	var id = crypto.generate_random_bytes(16).hex_encode()
	var out = FileAccess.open(path,FileAccess.WRITE)
	if out:
		out.store_string(id)
		out.close()
	return id

func start_guest(raw: String) -> String:
	stop()
	var parts = raw.strip_edges().split("/")
	if parts.size()!=2 or parts[1].length()!=32 or not parts[1].is_valid_hex_number(false):
		return "Paste the host's full connection string"
	var addr = parts[0].split(":")
	if addr.size()!=2 or not addr[0].is_valid_ip_address() or not addr[1].is_valid_int() or int(addr[1])<1 or int(addr[1])>65535:
		return "Invalid IP or port"
	var tcp = StreamPeerTCP.new()
	if tcp.connect_to_host(addr[0],int(addr[1]))!=OK:
		return "Cannot connect to this address"
	lan_key = parts[1].hex_decode()
	lan_profile = _profile()
	_begin(false)
	var connection = _create(0)
	connection.socket = tcp
	return ""

func _begin(server: bool) -> void:
	host = server
	local_id = 0 if server else -1
	busy = true
	nonce = crypto.generate_random_bytes(12).hex_encode()
	hello_at = 0

func _close(p) -> void:
	if p.socket:
		p.socket.disconnect_from_host()
	if p.friend and steam != null:
		steam.closeSessionWithUser(p.friend)
	p.stream = null
	p.socket = null
	p.ready = false
	peers.erase(p.slot)

func stop() -> void:
	busy = false
	for p in peers.values():
		_close(p)
	if listener != null:
		listener.stop()
		listener = null
	allowed = {}
	lan_key = PackedByteArray()
	endpoint = ""

func drop(slot: int, reason: String) -> void:
	if not peers.has(slot):
		return
	var tell = peers[slot].ready or not host
	_close(peers[slot])
	if not host:
		stop()
	if tell:
		dropped.emit(slot,reason)

func send(message: Array, reliable := true) -> void:
	for slot in ids():
		send_to(slot,message,reliable)

func send_to(slot: int, message: Array, reliable := true) -> void:
	if peers.has(slot) and peers[slot].ready:
		var p = peers[slot]
		_send(p,[wire_id,p.ticket,message],reliable)

func _mac(bytes: PackedByteArray, from_server: bool) -> PackedByteArray:
	var ctx = HMACContext.new()
	ctx.start(HashingContext.HASH_SHA256,lan_key)
	ctx.update(PackedByteArray([1 if from_server else 0]))
	ctx.update(bytes)
	return ctx.finish()

func _send(p, value: Array, reliable := true) -> void:
	var bytes = var_to_bytes(value)
	if bytes.size()>MAX_BYTES:
		p.issue = "Packet size exceeded"
		return
	if p.friend:
		var status = steam.sendMessageToUser(p.friend,bytes,41 if reliable else 33,CHANNEL)
		if reliable and status!=1 and p.ready:
			p.issue = "Steam send error (%s)" % status
	elif p.stream != null:
		var frame = PackedByteArray()
		frame.resize(8)
		p.tx += 1
		frame.encode_s64(0,p.tx)
		frame.append_array(bytes)
		frame.append_array(_mac(frame,host))
		if p.stream.put_packet(frame)!=OK:
			p.issue = "Could not send TCP packet"

func _dispatch(p, bytes: PackedByteArray, now: int) -> void:
	if bytes.size()<12 or bytes.size()>MAX_BYTES+40:
		return
	if not p.friend:
		if bytes.size()<52:
			return
		var body = bytes.slice(0,bytes.size()-32)
		if not crypto.constant_time_compare(_mac(body,not host),bytes.slice(bytes.size()-32)):
			p.issue = "Invalid LAN game code"
			return
		if body.decode_s64(0)!=p.rx+1:
			p.issue = "Packets arrived out of order"
			return
		p.rx += 1
		bytes = body.slice(8)
	var a = bytes_to_var(bytes)
	if not (a is Array) or a.size()<3 or not a[0] is String:
		return
	if a[0]!=wire_id:
		if not p.ready and a[0].begins_with("OD/"):
			if host and a[1]=="join":
				_send(p,[wire_id,"version",a[2]])
			p.issue = "Game or mod versions differ. Everyone should update the game in Steam."
		return
	if p.ready:
		if a[1]==p.ticket and a[2] is Array:
			p.last_rx = now
			received.emit(p.slot,a[2])
		return
	if host and a[1]=="join" and a.size()==4 and a[2] is String and a[2].length()==24:
		if not p.friend:
			if not a[3] is String or a[3].length()!=32 or not a[3].is_valid_hex_number(false):
				return
			p.profile = ("lan/"+a[3]).sha256_text()
			var taken = []
			for other in peers.values():
				if other!=p and not other.profile.is_empty():
					taken.append(other.profile)
			var base = p.profile
			for index in range(1,MAX_GUESTS+1):
				if not taken.has(p.profile):
					break
				p.profile = (base+"/"+str(index)).sha256_text()
		if p.challenge!=a[2] or p.ticket.is_empty():
			p.challenge = a[2]
			p.ticket = crypto.generate_random_bytes(12).hex_encode()
		_send(p,[wire_id,"welcome",p.challenge,p.ticket,p.slot])
	elif not host and a[1]=="welcome" and a.size()==5 and a[2]==nonce and a[3] is String and a[3].length()==24 and a[4] is int and a[4]>=1 and a[4]<=MAX_GUESTS:
		local_id = a[4]
		p.ticket = a[3]
		_send(p,[wire_id,"ack",p.ticket])
		p.ready = true
	elif host and a[1]=="ack" and not p.ticket.is_empty() and a[2]==p.ticket:
		p.ready = true
	if p.ready:
		p.last_rx = now
		joined.emit(p.slot)

func _poll_tcp(p, now: int) -> void:
	p.socket.poll()
	if p.socket.get_status()==StreamPeerTCP.STATUS_CONNECTED:
		if p.stream == null:
			p.socket.set_no_delay(true)
			p.stream = PacketPeerStream.new()
			p.stream.input_buffer_max_size = 262144
			p.stream.output_buffer_max_size = 262144
			p.stream.stream_peer = p.socket
		for i in 64:
			if p.stream == null or not p.issue.is_empty() or p.stream.get_available_packet_count()==0:
				break
			_dispatch(p,p.stream.get_packet(),now)
	elif p.socket.get_status()!=StreamPeerTCP.STATUS_CONNECTING:
		p.issue = "Connection closed, or the world already has five players"

func poll(now: int) -> void:
	if not busy:
		return
	if not allowed.is_empty():
		for packet in steam.receiveMessagesOnChannel(CHANNEL,128):
			if not busy:
				return
			if not packet is Dictionary or not packet.get("payload") is PackedByteArray:
				continue
			var id = int(packet.get("identity",packet.get("steam_id",0)))
			if not allowed.has(id):
				continue
			var slot = allowed[id]
			if not peers.has(slot):
				_create(slot,id)
			_dispatch(peers[slot],packet.payload,now)
	elif listener:
		for attempt in 4:
			if not listener.is_connection_available():
				break
			var incoming = listener.take_connection()
			if incoming == null:
				break
			var free_slot = 0
			for i in range(1,MAX_GUESTS+1):
				if not peers.has(i):
					free_slot = i
					break
			if free_slot:
				var peer = _create(free_slot)
				peer.socket = incoming
			else:
				incoming.disconnect_from_host()
	for p in peers.values():
		if p.socket:
			_poll_tcp(p,now)
		if not busy or not peers.has(p.slot):
			continue
		if not host and not p.ready and now>=hello_at and (p.friend!=0 or p.stream!=null):
			_send(p,[wire_id,"join",nonce,"" if p.friend else lan_profile])
			hello_at = now+1400
		if not p.issue.is_empty():
			drop(p.slot,p.issue)
		elif now-p.last_rx > (IDLE_MS if p.ready else (6500 if host else 45000)):
			drop(p.slot,"No response. Check your friend, the mod version and the network")
