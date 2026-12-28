class_name NatureCalendar
extends RefCounted
## Il mese di gioco per funghi e fiori. Se GameTime ha un calendario (month()),
## usa quello; altrimenti parte da START_MONTH e conta DAYS_PER_MONTH giorni al mese.
## Il ripiego serve ai test che passano un orologio senza calendario.

const START_MONTH := 9  # settembre: il mese dei funghi
const DAYS_PER_MONTH := 30

const MONTH_NAMES := ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio",
	"agosto", "settembre", "ottobre", "novembre", "dicembre"]


static func month_of(time: Object) -> int:
	if time == null:
		return START_MONTH
	if time.has_method("month"):
		return int(time.call("month")) + 1  # GameTime.month() parte da 0 = gennaio
	var day: int = time.call("day") if time.has_method("day") else 1
	return month_for_day(day)


static func month_for_day(day: int) -> int:
	@warning_ignore("integer_division")
	return (START_MONTH - 1 + (maxi(day, 1) - 1) / DAYS_PER_MONTH) % 12 + 1


static func month_name(month: int) -> String:
	return MONTH_NAMES[clampi(month, 1, 12) - 1]
