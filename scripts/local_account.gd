extends RefCounted
## Offline account gate. Save files stay local and use the existing profile key.
const Data = preload("res://scripts/profile.gd")
const ROUNDS := 600000
const BAD := "The password is incorrect."
const UNAVAILABLE := "Could not open the local account file."

static func location(account: String) -> String:
	var key := account.strip_edges().to_lower().sha256_text().left(24)
	return Data.save_root.path_join(key + ".account")

# PBKDF2-HMAC-SHA256, one 32-byte block. Run on a worker thread.
static func derive(password: String, salt: PackedByteArray, rounds: int) -> PackedByteArray:
	var crypto := Crypto.new()
	var key := password.to_utf8_buffer()
	var u := crypto.hmac_digest(HashingContext.HASH_SHA256,key,salt + PackedByteArray([0,0,0,1]))
	var accum := u.duplicate()
	for i in range(1,rounds):
		u = crypto.hmac_digest(HashingContext.HASH_SHA256,key,u)
		for j in [0,8,16,24]:
			accum.encode_s64(j,accum.decode_s64(j) ^ u.decode_s64(j))
	key.fill(0)
	return accum

static func login(path: String, password: String) -> String:
	if password.is_empty(): return "Enter a password."
	var c := Crypto.new()
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if not file or file.get_length() != 48: return UNAVAILABLE
		var salt := file.get_buffer(16)
		var stored := file.get_buffer(32)
		file.close()
		if stored.size() != 32 or salt.size() != 16: return UNAVAILABLE
		return "" if c.constant_time_compare(stored,derive(password,salt,ROUNDS)) else BAD
	var salt := c.generate_random_bytes(16)
	if salt.size() != 16: return UNAVAILABLE
	var hash := derive(password,salt,ROUNDS)
	if hash.size() != 32: return UNAVAILABLE
	var tmp := path + ".new"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if not file: return UNAVAILABLE
	var ok := file.store_buffer(salt + hash)
	file.close()
	if not ok or FileAccess.file_exists(path) or DirAccess.rename_absolute(tmp,path) != OK:
		DirAccess.remove_absolute(tmp)
		return UNAVAILABLE
	return ""
