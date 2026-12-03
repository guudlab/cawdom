extends GutTest
## Yerel ağ oda kodu: adres <-> kısa kod.


func test_home_router_address_gives_four_chars() -> void:
	var code := RoomCode.encode("192.168.1.20")
	assert_eq(code.length(), 4)
	assert_eq(RoomCode.decode(code), "192.168.1.20")


func test_hotspot_and_private_ranges_round_trip() -> void:
	for address in ["172.20.10.2", "172.16.0.1", "172.31.255.254", "10.0.0.5", "10.255.1.200"]:
		var code := RoomCode.encode(address)
		assert_eq(code.length(), 5, address)
		assert_eq(RoomCode.decode(code), address)


func test_other_addresses_use_seven_chars() -> void:
	for address in ["100.64.3.4", "255.255.255.255", "1.2.3.4"]:
		var code := RoomCode.encode(address)
		assert_eq(code.length(), 7, address)
		assert_eq(RoomCode.decode(code), address)
		assert_eq(RoomCode.decode(RoomCode.pretty(code)), address, "tireli yazım da çözülür")


func test_lowercase_and_spaces_are_accepted() -> void:
	var code := RoomCode.encode("192.168.0.42")
	assert_eq(RoomCode.decode(" %s " % code.to_lower()), "192.168.0.42")


func test_codes_avoid_confusing_characters() -> void:
	for address in ["192.168.0.0", "192.168.255.255", "10.0.0.0", "172.31.255.255"]:
		var code := RoomCode.encode(address)
		for ch in ["I", "O", "0", "1"]:
			assert_false(code.contains(ch), "%s içinde %s" % [code, ch])


func test_invalid_input() -> void:
	assert_eq(RoomCode.encode("not an ip"), "")
	assert_eq(RoomCode.encode("192.168.1"), "")
	assert_eq(RoomCode.encode("192.168.1.300"), "")
	assert_eq(RoomCode.decode("ABC"), "", "kısa")
	assert_eq(RoomCode.decode("AB0D"), "", "alfabede olmayan karakter")
	assert_eq(RoomCode.decode("9AAA"), "", "4 karakterde 16 biti aşan değer")
	assert_eq(RoomCode.decode("99999"), "", "172 aralığı dışı")


func test_resolve_accepts_address_or_code() -> void:
	assert_eq(RoomCode.resolve("192.168.1.20"), "192.168.1.20")
	assert_eq(RoomCode.resolve(RoomCode.encode("172.20.10.3")), "172.20.10.3")
	assert_eq(RoomCode.resolve("   "), "")
	assert_eq(RoomCode.resolve("XX"), "")
