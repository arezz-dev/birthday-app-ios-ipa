extends RefCounted

const MONTH_NAMES: Array[String] = [
	"January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December"
]

const MONTH_SHORT: Array[String] = [
	"Jan", "Feb", "Mar", "Apr", "May", "Jun",
	"Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
]

const WEEKDAY_NAMES: Array[String] = [
	"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"
]

const LANDMARK_AGES: Array[int] = [
	1, 5, 10, 13, 16, 18, 20, 21, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100, 105, 110, 120
]

const BIRTHSTONES: Array[Dictionary] = [
	{"name": "Garnet", "meaning": "Protection & Strength", "color": Color(0.75, 0.16, 0.25)},
	{"name": "Amethyst", "meaning": "Calm & Wisdom", "color": Color(0.60, 0.35, 0.88)},
	{"name": "Aquamarine", "meaning": "Courage & Clarity", "color": Color(0.28, 0.78, 0.86)},
	{"name": "Diamond", "meaning": "Strength & Purity", "color": Color(0.82, 0.90, 1.0)},
	{"name": "Emerald", "meaning": "Growth & Renewal", "color": Color(0.18, 0.76, 0.45)},
	{"name": "Pearl", "meaning": "Balance & Integrity", "color": Color(0.95, 0.92, 0.86)},
	{"name": "Ruby", "meaning": "Passion & Vitality", "color": Color(0.90, 0.18, 0.30)},
	{"name": "Peridot", "meaning": "Joy & Harmony", "color": Color(0.56, 0.84, 0.26)},
	{"name": "Sapphire", "meaning": "Truth & Focus", "color": Color(0.20, 0.44, 0.92)},
	{"name": "Opal", "meaning": "Creativity & Hope", "color": Color(0.82, 0.62, 0.94)},
	{"name": "Topaz", "meaning": "Warmth & Success", "color": Color(0.96, 0.66, 0.20)},
	{"name": "Turquoise", "meaning": "Luck & Friendship", "color": Color(0.18, 0.78, 0.74)}
]

const CHINESE_ANIMALS: Array[Dictionary] = [
	{"name": "Rat", "trait": "Clever & Quick"},
	{"name": "Ox", "trait": "Steady & Dependable"},
	{"name": "Tiger", "trait": "Bold & Confident"},
	{"name": "Rabbit", "trait": "Gentle & Creative"},
	{"name": "Dragon", "trait": "Energetic & Ambitious"},
	{"name": "Snake", "trait": "Wise & Intuitive"},
	{"name": "Horse", "trait": "Free-spirited & Warm"},
	{"name": "Goat", "trait": "Kind & Artistic"},
	{"name": "Monkey", "trait": "Curious & Playful"},
	{"name": "Rooster", "trait": "Sharp & Honest"},
	{"name": "Dog", "trait": "Loyal & Supportive"},
	{"name": "Pig", "trait": "Generous & Optimistic"}
]

const CHINESE_ELEMENTS: Array[String] = ["Wood", "Fire", "Earth", "Metal", "Water"]

static func is_leap_year(year: int) -> bool:
	return (year % 4 == 0 and year % 100 != 0) or (year % 400 == 0)

static func days_in_month(year: int, month: int) -> int:
	match month:
		1, 3, 5, 7, 8, 10, 12:
			return 31
		4, 6, 9, 11:
			return 30
		2:
			return 29 if is_leap_year(year) else 28
		_:
			return 30

static func clamp_day(year: int, month: int, day: int) -> int:
	return clampi(day, 1, days_in_month(year, month))

static func get_birthday_date_for_year(year: int, b_month: int, b_day: int, leap_mode: int) -> Dictionary:
	var m: int = clampi(b_month, 1, 12)
	var d: int = b_day
	if m == 2 and d == 29 and not is_leap_year(year):
		if leap_mode == 1:
			return {"year": year, "month": 3, "day": 1}
		return {"year": year, "month": 2, "day": 28}
	d = clamp_day(year, m, d)
	return {"year": year, "month": m, "day": d}

static func to_unix_local_naive(year: int, month: int, day: int, hour: int = 0, minute: int = 0, second: int = 0) -> int:
	var dt: Dictionary = {
		"year": year,
		"month": month,
		"day": day,
		"hour": hour,
		"minute": minute,
		"second": second
	}
	return Time.get_unix_time_from_datetime_dict(dt)

static func format_date_long(year: int, month: int, day: int) -> String:
	var u: int = to_unix_local_naive(year, month, day, 12, 0, 0)
	var dt: Dictionary = Time.get_datetime_dict_from_unix_time(u)
	var wd: String = WEEKDAY_NAMES[clampi(int(dt.weekday), 0, 6)]
	var mn: String = MONTH_NAMES[clampi(month - 1, 0, 11)]
	return "%s, %s %d, %d" % [wd, mn, day, year]

static func format_date_medium(year: int, month: int, day: int) -> String:
	var mn: String = MONTH_SHORT[clampi(month - 1, 0, 11)]
	return "%s %d, %d" % [mn, day, year]

static func get_weekday_name(year: int, month: int, day: int) -> String:
	var u: int = to_unix_local_naive(year, month, day, 12, 0, 0)
	var dt: Dictionary = Time.get_datetime_dict_from_unix_time(u)
	return WEEKDAY_NAMES[clampi(int(dt.weekday), 0, 6)]

static func format_time(hour: int, minute: int, use_24h: bool) -> String:
	if use_24h:
		return "%02d:%02d" % [clampi(hour, 0, 23), clampi(minute, 0, 59)]
	var suffix: String = "AM" if hour < 12 else "PM"
	var h12: int = hour % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, clampi(minute, 0, 59), suffix]

static func format_number(value: int) -> String:
	var neg: bool = value < 0
	var s: String = str(abs(value))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-" + out) if neg else out

static func get_western_zodiac(month: int, day: int) -> Dictionary:
	var md: int = month * 100 + day
	if md >= 321 and md <= 419:
		return {"name": "Aries", "symbol": "\u2648", "element": "Fire", "range": "Mar 21 - Apr 19", "planet": "Mars"}
	elif md >= 420 and md <= 520:
		return {"name": "Taurus", "symbol": "\u2649", "element": "Earth", "range": "Apr 20 - May 20", "planet": "Venus"}
	elif md >= 521 and md <= 620:
		return {"name": "Gemini", "symbol": "\u264A", "element": "Air", "range": "May 21 - Jun 20", "planet": "Mercury"}
	elif md >= 621 and md <= 722:
		return {"name": "Cancer", "symbol": "\u264B", "element": "Water", "range": "Jun 21 - Jul 22", "planet": "Moon"}
	elif md >= 723 and md <= 822:
		return {"name": "Leo", "symbol": "\u264C", "element": "Fire", "range": "Jul 23 - Aug 22", "planet": "Sun"}
	elif md >= 823 and md <= 922:
		return {"name": "Virgo", "symbol": "\u264D", "element": "Earth", "range": "Aug 23 - Sep 22", "planet": "Mercury"}
	elif md >= 923 and md <= 1022:
		return {"name": "Libra", "symbol": "\u264E", "element": "Air", "range": "Sep 23 - Oct 22", "planet": "Venus"}
	elif md >= 1023 and md <= 1121:
		return {"name": "Scorpio", "symbol": "\u264F", "element": "Water", "range": "Oct 23 - Nov 21", "planet": "Pluto"}
	elif md >= 1122 and md <= 1221:
		return {"name": "Sagittarius", "symbol": "\u2650", "element": "Fire", "range": "Nov 22 - Dec 21", "planet": "Jupiter"}
	elif md >= 1222 or md <= 119:
		return {"name": "Capricorn", "symbol": "\u2651", "element": "Earth", "range": "Dec 22 - Jan 19", "planet": "Saturn"}
	elif md >= 120 and md <= 218:
		return {"name": "Aquarius", "symbol": "\u2652", "element": "Air", "range": "Jan 20 - Feb 18", "planet": "Uranus"}
	return {"name": "Pisces", "symbol": "\u2653", "element": "Water", "range": "Feb 19 - Mar 20", "planet": "Neptune"}

static func get_chinese_zodiac(year: int) -> Dictionary:
	var idx: int = posmod(year - 4, 12)
	var elem_idx: int = int(floor(float(posmod(year - 4, 10)) / 2.0))
	var polarity: String = "Yang" if posmod(year - 4, 2) == 0 else "Yin"
	var animal: Dictionary = CHINESE_ANIMALS[idx]
	return {
		"name": str(animal.name),
		"trait": str(animal.trait),
		"element": CHINESE_ELEMENTS[clampi(elem_idx, 0, 4)],
		"polarity": polarity
	}

static func get_birthstone(month: int) -> Dictionary:
	return BIRTHSTONES[clampi(month - 1, 0, 11)]

static func get_generation(year: int) -> String:
	if year >= 2025:
		return "Generation Beta"
	elif year >= 2013:
		return "Generation Alpha"
	elif year >= 1997:
		return "Generation Z"
	elif year >= 1981:
		return "Millennial"
	elif year >= 1965:
		return "Generation X"
	elif year >= 1946:
		return "Baby Boomer"
	elif year >= 1928:
		return "Silent Generation"
	return "Greatest Generation"

static func get_season(month: int, day: int) -> String:
	var md: int = month * 100 + day
	if md >= 320 and md <= 620:
		return "Spring"
	elif md >= 621 and md <= 921:
		return "Summer"
	elif md >= 922 and md <= 1220:
		return "Autumn"
	return "Winter"

static func get_half_birthday(next_bday_year: int, b_month: int, b_day: int) -> Dictionary:
	var total_m: int = b_month + 6
	var y: int = next_bday_year
	if total_m > 12:
		total_m -= 12
	else:
		y -= 1
	var d: int = clamp_day(y, total_m, b_day)
	return {"year": y, "month": total_m, "day": d}

static func compute_snapshot(settings: Dictionary) -> Dictionary:
	var now_dt: Dictionary = Time.get_datetime_dict_from_system(false)
	var n_year: int = int(now_dt.year)
	var n_month: int = int(now_dt.month)
	var n_day: int = int(now_dt.day)
	var n_hour: int = int(now_dt.hour)
	var n_min: int = int(now_dt.minute)
	var n_sec: int = int(now_dt.second)
	var now_unix: int = to_unix_local_naive(n_year, n_month, n_day, n_hour, n_min, n_sec)

	var b_year: int = int(settings.get("birth_year", 1998))
	var b_month: int = int(settings.get("birth_month", 6))
	var b_day: int = clamp_day(b_year, b_month, int(settings.get("birth_day", 15)))
	var b_hour: int = clampi(int(settings.get("birth_hour", 9)), 0, 23)
	var b_min: int = clampi(int(settings.get("birth_minute", 0)), 0, 59)
	var leap_mode: int = int(settings.get("leap_mode", 0))

	var birth_unix: int = to_unix_local_naive(b_year, b_month, b_day, b_hour, b_min, 0)
	var this_year_bday: Dictionary = get_birthday_date_for_year(n_year, b_month, b_day, leap_mode)
	var is_birthday_today: bool = (n_month == int(this_year_bday.month) and n_day == int(this_year_bday.day))

	var this_year_unix: int = to_unix_local_naive(
		int(this_year_bday.year), int(this_year_bday.month), int(this_year_bday.day), b_hour, b_min, 0
	)

	var next_bday: Dictionary
	var last_bday: Dictionary
	if is_birthday_today:
		last_bday = this_year_bday
		next_bday = get_birthday_date_for_year(n_year + 1, b_month, b_day, leap_mode)
	elif now_unix < this_year_unix:
		next_bday = this_year_bday
		last_bday = get_birthday_date_for_year(n_year - 1, b_month, b_day, leap_mode)
	else:
		last_bday = this_year_bday
		next_bday = get_birthday_date_for_year(n_year + 1, b_month, b_day, leap_mode)

	var next_bday_unix: int = to_unix_local_naive(
		int(next_bday.year), int(next_bday.month), int(next_bday.day), b_hour, b_min, 0
	)
	var last_bday_unix: int = to_unix_local_naive(
		int(last_bday.year), int(last_bday.month), int(last_bday.day), b_hour, b_min, 0
	)

	# Countdown values
	var diff_sec: int = maxi(0, next_bday_unix - now_unix)
	var cd_days: int = int(diff_sec / 86400)
	var rem: int = diff_sec % 86400
	var cd_hours: int = int(rem / 3600)
	rem = rem % 3600
	var cd_minutes: int = int(rem / 60)
	var cd_seconds: int = rem % 60

	# Year progress
	var span_sec: float = maxf(1.0, float(next_bday_unix - last_bday_unix))
	var elapsed_since_last: int = maxi(0, now_unix - last_bday_unix)
	var days_since_last: int = int(elapsed_since_last / 86400)
	var year_progress: float = 1.0 if is_birthday_today else clampf(float(elapsed_since_last) / span_sec, 0.0, 1.0)

	# Exact age calculation (Years, Months, Days)
	var age_years: int = n_year - b_year
	var age_months: int = n_month - b_month
	var age_days: int = n_day - b_day
	if age_days < 0:
		age_months -= 1
		var prev_m: int = n_month - 1
		var prev_y: int = n_year
		if prev_m <= 0:
			prev_m = 12
			prev_y -= 1
		age_days += days_in_month(prev_y, prev_m)
	if age_months < 0:
		age_years -= 1
		age_months += 12
	if age_years < 0:
		age_years = 0
		age_months = 0
		age_days = 0

	var turning_age: int = maxi(0, int(next_bday.year) - b_year)
	var lived_sec: int = maxi(0, now_unix - birth_unix)
	var total_days_lived: int = int(lived_sec / 86400)
	var total_hours_lived: int = int(lived_sec / 3600)
	var total_minutes_lived: int = int(lived_sec / 60)
	var total_weeks_lived: int = int(total_days_lived / 7)

	# Estimates
	var heartbeats: int = total_minutes_lived * 72
	var breaths: int = total_minutes_lived * 16
	var sleep_days: int = int(float(total_days_lived) / 3.0)

	# Exact fractional age for planetary calculations
	var earth_years_exact: float = float(total_days_lived) / 365.2425

	# Half birthday
	var half_bday: Dictionary = get_half_birthday(int(next_bday.year), b_month, b_day)
	var half_unix: int = to_unix_local_naive(int(half_bday.year), int(half_bday.month), int(half_bday.day), 0, 0, 0)
	if half_unix <= now_unix:
		half_bday = get_half_birthday(int(next_bday.year) + 1, b_month, b_day)
		half_unix = to_unix_local_naive(int(half_bday.year), int(half_bday.month), int(half_bday.day), 0, 0, 0)
	var days_to_half: int = maxi(0, int(ceil(float(half_unix - now_unix) / 86400.0)))

	# Next landmark age milestone
	var next_landmark: int = (int(age_years / 10) + 1) * 10
	for a in LANDMARK_AGES:
		if a > age_years:
			next_landmark = a
			break
	var landmark_date: Dictionary = get_birthday_date_for_year(b_year + next_landmark, b_month, b_day, leap_mode)
	var landmark_unix: int = to_unix_local_naive(int(landmark_date.year), int(landmark_date.month), int(landmark_date.day), 0, 0, 0)
	var days_to_landmark: int = maxi(0, int(ceil(float(landmark_unix - now_unix) / 86400.0)))

	# Next 1,000-day milestone
	var next_1k_days: int = (int(total_days_lived / 1000) + 1) * 1000
	var days_to_1k: int = next_1k_days - total_days_lived
	var date_1k: Dictionary = Time.get_datetime_dict_from_unix_time(birth_unix + next_1k_days * 86400)

	# Next 10,000-day milestone (or 1,000,000 minutes)
	var next_10k_days: int = (int(total_days_lived / 10000) + 1) * 10000
	var days_to_10k: int = next_10k_days - total_days_lived
	var date_10k: Dictionary = Time.get_datetime_dict_from_unix_time(birth_unix + next_10k_days * 86400)

	return {
		"is_birthday_today": is_birthday_today,
		"is_future_birth": birth_unix > now_unix,
		"birth_year": b_year,
		"birth_month": b_month,
		"birth_day": b_day,
		"birth_hour": b_hour,
		"birth_minute": b_min,
		"birth_weekday": get_weekday_name(b_year, b_month, b_day),
		"birth_date_text": format_date_medium(b_year, b_month, b_day),
		"next_bday": next_bday,
		"next_bday_text": format_date_long(int(next_bday.year), int(next_bday.month), int(next_bday.day)),
		"next_bday_weekday": get_weekday_name(int(next_bday.year), int(next_bday.month), int(next_bday.day)),
		"cd_days": cd_days,
		"cd_hours": cd_hours,
		"cd_minutes": cd_minutes,
		"cd_seconds": cd_seconds,
		"total_cd_hours": int(diff_sec / 3600),
		"total_cd_minutes": int(diff_sec / 60),
		"total_cd_seconds": diff_sec,
		"days_since_last": days_since_last,
		"year_progress": year_progress,
		"age_years": age_years,
		"age_months": age_months,
		"age_days": age_days,
		"turning_age": turning_age,
		"total_days_lived": total_days_lived,
		"total_weeks_lived": total_weeks_lived,
		"total_hours_lived": total_hours_lived,
		"total_minutes_lived": total_minutes_lived,
		"heartbeats": heartbeats,
		"breaths": breaths,
		"sleep_days": sleep_days,
		"zodiac": get_western_zodiac(b_month, b_day),
		"chinese_zodiac": get_chinese_zodiac(b_year),
		"birthstone": get_birthstone(b_month),
		"generation": get_generation(b_year),
		"season": get_season(b_month, b_day),
		"is_leap_baby": (b_month == 2 and b_day == 29),
		"half_bday_text": format_date_medium(int(half_bday.year), int(half_bday.month), int(half_bday.day)),
		"days_to_half": days_to_half,
		"next_landmark": next_landmark,
		"landmark_text": format_date_medium(int(landmark_date.year), int(landmark_date.month), int(landmark_date.day)),
		"days_to_landmark": days_to_landmark,
		"next_1k_days": next_1k_days,
		"days_to_1k": days_to_1k,
		"date_1k_text": format_date_medium(int(date_1k.year), int(date_1k.month), int(date_1k.day)),
		"next_10k_days": next_10k_days,
		"days_to_10k": days_to_10k,
		"date_10k_text": format_date_medium(int(date_10k.year), int(date_10k.month), int(date_10k.day)),
		"mercury_age": earth_years_exact / 0.2408467,
		"venus_age": earth_years_exact / 0.61519726,
		"mars_age": earth_years_exact / 1.8808158,
		"jupiter_age": earth_years_exact / 11.862615,
		"saturn_age": earth_years_exact / 29.447498
	}
