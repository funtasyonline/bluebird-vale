extends RefCounted
## Original 64-unit sign paintings for small buttons. One outline weight, one
## light source. Rasterise on first use only, independent of the window scale.
const MARKS := {
	"bag": '<path fill="#8c4733" d="M21 18V9Q21 4 28 4H36Q43 4 43 10V18H36V11H28V18Z"/><rect x="9" y="15" width="46" height="44" rx="11" fill="#b26035"/><path fill="#f2aa4d" d="M8 30V21Q8 13 17 13H47Q56 13 56 21V30Q32 43 8 30Z"/><path d="M14 22Q14 18 20 18H37" stroke="#ffe991" fill="none"/><path fill="#7a4030" d="M17 43H47V54H17Z"/><rect x="26" y="29" width="12" height="14" rx="3" fill="#ffe486"/>',
	"book": '<path fill="#4cadd4" d="M31 5Q43 18 53 26C68 44 55 58 32 58S-4 43 11 26Q26 14 31 5Z"/><path fill="#7aecdf" stroke="none" d="M30 12Q18 23 13 30C-4 57 64 57 51 31Q37 18 30 12Z"/><path d="M19 28L25 23" stroke="white" stroke-width="5"/><path d="M21 35V39M43 35V39M28 41Q32 46 36 41" fill="none" stroke-width="4"/>',
	"map": '<path fill="#ffdf8e" d="M4 14L22 6L42 14L59 6V50L42 58L22 50L4 58Z"/><path fill="#ddab63" d="M22 6L42 14V58L22 50Z"/><path d="M10 42Q11 23 25 35T43 35" stroke="#448b89" stroke-width="5" fill="none"/><path fill="#ed594a" d="M43 38Q19 10 43 8Q67 10 43 38Z"/><circle cx="43" cy="19" r="4" fill="#fff2c3" stroke="none"/>',
	"work": '<path fill="#b8683b" d="M35 22L43 30L16 59Q10 61 5 52Z"/><path fill="#a3ccdf" d="M20 16L31 5Q46 9 54 20L49 26L58 31L47 43L40 34L36 36Z"/><path d="M29 15L33 11L44 18" fill="none" stroke="white"/>',
	"skill": '<path fill="#663a33" d="M12 12L20 6H54V51L47 58H12Z"/><path fill="#fff0bc" d="M13 55Q8 47 17 43H53L48 50L50 55Z"/><path fill="#5983b2" d="M11 47V15Q11 6 19 6H51V44H17Z"/><path d="M19 8V42" stroke="#ffd576"/><path fill="#ffdf71" d="M35 11L39 21L47 25L39 29L35 39L31 29L23 25L31 21Z"/>',
	"album": '<rect x="11" y="5" width="42" height="54" rx="5" fill="#bc5043"/><path d="M20 7V57M9 18H18M9 45H18" stroke="#ffda74"/><path fill="#ffe79e" d="M36 13L41 24L51 26L43 34L44 45L36 40L27 45L29 34L22 26L32 24Z"/>',
	"mail": '<rect x="4" y="13" width="56" height="40" rx="6" fill="#ffeab0"/><path d="M7 49L32 27L57 49" fill="#e6b875"/><path fill="#fff8d9" d="M6 16L32 37L58 16Q57 12 52 12H12Q7 12 6 16Z"/><circle cx="32" cy="36" r="7" fill="#df5544"/>',
	"Trade": '<path fill="#8fe3bf" d="M6 18H38V6L59 23L38 36V28H6Z"/><path fill="#ffd26f" d="M59 47H26V59L5 42L26 29V37H59Z"/>',
	"status": '<path fill="#5d91ba" d="M7 57Q7 35 32 35Q57 35 57 57Z"/><path fill="#ffdf7b" d="M19 37L32 52L45 37Z"/><circle cx="32" cy="21" r="16" fill="#ffdb9f"/><path fill="#ae6034" d="M15 26Q9 6 31 5Q53 4 49 27L39 17L28 23L28 16Z"/>',
	"friends": '<path fill="#73c6ce" d="M24 54Q22 32 42 32Q61 34 60 54Z"/><circle cx="42" cy="20" r="13" fill="#9be3db"/><path fill="#e47b43" d="M3 58Q3 36 22 36Q41 36 41 58Z"/><circle cx="22" cy="24" r="14" fill="#ffc477"/>',
	"Party": '<path fill="#75b9ce" d="M5 55Q5 34 23 34Q41 34 41 55Z"/><circle cx="23" cy="21" r="14" fill="#ffdb9d"/><path fill="#a6e372" d="M42 24H52V35H62V45H52V56H42V45H31V35H42Z"/>',
	"PvP": '<path fill="#ffc75d" d="M8 7L22 10L51 46L45 52L10 21Z"/><path fill="#d6eeff" d="M56 7L42 10L13 46L19 52L54 21Z"/><path d="M34 55L53 36M11 36L30 55M12 53L17 48M47 48L52 53" stroke-width="7"/>',
	"emotes": '<circle cx="32" cy="32" r="27" fill="#ffcb4a"/><path d="M15 20Q22 12 30 12" fill="none" stroke="#fff5b9"/><path d="M21 26V31M43 26V31" stroke-width="5"/><path d="M19 39Q33 44 45 39Q31 62 19 39Z" fill="#ce6447"/>',
	"motions": '<circle cx="37" cy="12" r="8" fill="#ffedb7"/><path d="M9 23L30 26L54 15M33 24L26 39L13 55M27 38L42 41L49 55" fill="none" stroke-width="11"/><path d="M9 23L30 26L54 15M33 24L26 39L13 55M27 38L42 41L49 55" fill="none" stroke="#ffca68" stroke-width="6"/>',
	"settings": '<path fill="#d9a95f" d="M25 4H39L41 12L47 15L54 12L61 24L54 30V35L61 40L54 52L46 49L41 52L39 60H25L23 52L17 49L10 52L3 40L10 35V29L3 24L10 12L17 15L23 12Z"/><circle cx="32" cy="32" r="16" fill="#ffdf82"/><circle cx="32" cy="32" r="8" fill="#456481"/>',
	"chat": '<path fill="#fff0be" d="M17 46Q4 42 4 28Q4 7 32 7Q60 7 60 28Q60 47 31 47L14 58Z"/><path d="M19 28H20M32 28H33M44 28H45" stroke-width="6"/>',
	"eat": '<path fill="#f3ae52" d="M6 33C-1 2 62 2 58 33L49 47H14Z"/><path d="M17 21L21 28M29 17L34 25M42 18L47 25" stroke="#fff0ae" stroke-width="5"/><path fill="#c7e7ec" d="M3 37H61L46 54H18Z"/>',
	"strike": '<path fill="#c7ebfb" d="M19 36L43 8L59 5L56 21L28 45Z"/><path d="M28 36L51 13" stroke="white"/><path fill="#aa5d38" d="M23 34L30 41L12 59L5 52Z"/><path fill="#ffd267" d="M10 31L15 25L39 49L33 54Z"/>',
	"guard": '<path fill="#ffc86b" d="M6 14L32 4L58 14Q58 49 32 60Q6 49 6 14Z"/><path fill="#487ec4" d="M14 20L32 13L50 20Q49 41 32 51Q15 41 14 20Z"/><path fill="#8bd2ed" stroke="none" d="M32 16V47Q18 38 17 22Z"/>',
	"magic": '<path fill="#c693f4" d="M9 51L40 20L47 27L16 58Q6 60 9 51Z"/><path fill="#ffe17f" d="M41 3L46 15L60 20L46 26L41 40L35 26L21 20L35 15Z"/><path d="M13 9V21M7 15H19M51 42V54M45 48H57" stroke="#fff9d3"/>',
	"skills": '<path fill="#f57840" d="M33 4C33 16 50 19 49 32L55 24C68 47 46 60 32 60C10 60 1 43 10 25L19 34Q17 20 33 4Z"/><path fill="#ffe27c" d="M33 26Q31 36 23 41Q17 54 32 56Q50 53 40 41Z"/>',
	"flee": '<path fill="#b96d48" d="M13 7H41L36 31Q58 32 59 48V55H8V41L15 32Z"/><path fill="#ffcf66" d="M10 6H44V17H10ZM8 47H59V56H8Z"/><path d="M3 25H20M4 34H14" stroke="#fff1bc" stroke-width="5"/>',
}
static var cache := {}

static func icon(key: String) -> Texture2D:
	if not cache.has(key):
		var im:=Image.new()
		var svg: String='<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><g stroke="#382434" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round">'+MARKS[key]+'</g></svg>'
		if im.load_svg_from_string(svg,2.)!=OK: return null
		im.generate_mipmaps()
		cache[key]=ImageTexture.create_from_image(im)
	return cache[key]
