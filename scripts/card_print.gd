extends RefCounted
## Foil border and enamel back for the card album. All dimensions use
## the same 300 x 420 printing area as the full-size card in the viewer.

const GILT := """
<linearGradient id="foil" x1="0%" y1="0%" x2="85%" y2="100%">
 <stop stop-color="#864327"/>
 <stop offset=".10" stop-color="#fff4ae"/>
 <stop offset=".28" stop-color="#cb7826"/>
 <stop offset=".39" stop-color="#ffe189"/>
 <stop offset=".47" stop-color="#ffffe0"/>
 <stop offset=".61" stop-color="#e2a03f"/>
 <stop offset=".86" stop-color="#ffc95f"/>
 <stop offset="1" stop-color="#874628"/>
</linearGradient>
<linearGradient id="gilt" x1="0%" y1="0%" x2="0%" y2="100%">
 <stop stop-color="#fff9ca"/>
 <stop offset=".43" stop-color="#f3b331"/>
 <stop offset=".70" stop-color="#b05b15"/>
 <stop offset="1" stop-color="#ffe49a"/>
</linearGradient>
<radialGradient id="paper" cx="45%" cy="46%" r="67%">
 <stop stop-color="#ffffea"/>
 <stop offset=".73" stop-color="#fff0c9"/>
 <stop offset="1" stop-color="#d9a464"/>
</radialGradient>
<radialGradient id="velvet" cx="42%" cy="36%" r="70%">
 <stop stop-color="#41beb5"/>
 <stop offset=".58" stop-color="#176681"/>
 <stop offset="1" stop-color="#1d224d"/>
</radialGradient>
"""

const RIM := """
<rect x="2" y="2" width="296" height="416" rx="19" fill="url(#foil)" stroke="#4d2734" stroke-width="4"/>
<rect x="5" y="5" width="290" height="410" rx="16" fill="none" stroke="#fff2b6" stroke-width="2"/>
<rect x="9" y="9" width="282" height="402" rx="13" fill="url(#enamel)" stroke="#704132" stroke-width="2"/>
<rect x="12" y="12" width="276" height="396" rx="11" fill="none" stroke="url(#foil)" stroke-width="1.5"/>
"""

const FRONT := """
<path fill="url(#paper)" stroke="url(#foil)" stroke-width="2" d="M17 56H283V391Q272 391 270 403H30Q28 391 17 391Z"/>
<path fill="none" stroke="#b5743b" stroke-width="1.5" d="M24 336V387L36 397H264L276 387V336"/>
<path fill="url(#foil)" d="M14 49H286V319H14Z"/>
<path fill="#4a2633" d="M16 51H284V317H16Z"/>
<path fill="none" stroke="url(#foil)" d="M20 45H280"/>
<path fill="url(#foil)" d="M21 29Q27 28 28 21Q29 28 35 29Q29 30 28 37Q27 30 21 29Z"/>
<path fill="#552c33" d="M30 302H270L261 314L270 328H30L39 314Z"/>
<path fill="url(#gilt)" stroke="#643021" stroke-width="1.2" d="M34 299H266L257 312L266 325H34L43 312Z"/>
<path fill="url(#enamel)" stroke="#643021" stroke-width="2" d="M68 296Q150 286 232 296V324Q150 316 68 324Z"/>
<path fill="none" stroke="url(#foil)" stroke-width="2.5" d="M68 296Q150 286 232 296V324Q150 316 68 324Z"/>
<path fill="url(#foil)" d="M80 308L85 303L90 308L85 313ZM210 308L215 303L220 308L215 313Z"/>
<path fill="none" stroke="#af7330" stroke-width="1" d="M80 390H136M164 390H220"/>
<path fill="url(#gilt)" d="M137 390Q147 388 150 381Q153 388 163 390Q153 391 150 399Q147 391 137 390Z"/>
"""

const BACK := """
<path fill="url(#velvet)" stroke="url(#foil)" stroke-width="2" d="M22 58Q58 58 58 22H242Q242 58 278 58V362Q242 362 242 398H58Q58 362 22 362Z"/>
<path fill="none" stroke="#91ede3" stroke-width="1.25" d="M31 72Q72 72 72 32H228Q228 72 269 72V348Q228 348 228 388H72Q72 348 31 348Z"/>
<path fill="none" stroke="url(#foil)" stroke-width="3" d="M150 49Q186 138 258 210Q186 282 150 371Q114 282 42 210Q114 138 150 49Z"/>
<circle cx="150" cy="210" r="82" fill="none" stroke="url(#foil)" stroke-width="4"/>
<circle cx="150" cy="210" r="74" fill="url(#enamel)" stroke="#91ede3" stroke-width="1.5"/>
<path fill="url(#gilt)" stroke="#6f3921" stroke-width="2" d="M150 110L163 180L197 163L180 197L230 210L180 223L197 257L163 240L150 310L137 240L103 257L120 223L70 210L120 197L103 163L137 180Z"/>
<path fill="#fff5bc" d="M150 110V210L137 180ZM150 310V210L163 240ZM70 210H150L120 197ZM230 210H150L180 223Z"/>
<circle cx="150" cy="210" r="26" fill="url(#foil)" stroke="#915121" stroke-width="3"/>
<circle cx="150" cy="210" r="19" fill="url(#velvet)" stroke="#fff1af" stroke-width="2"/>
<path fill="#fbffeb" d="M134 210Q147 208 150 194Q153 208 166 210Q153 212 150 226Q147 212 134 210Z"/>
"""

const CORNER := """
<path d="M20 42Q18 17 42 20Q30 23 29 29Q23 30 20 42Z" fill="url(#foil)"/>
<path d="M57 38Q97 35 95 66Q93 81 77 79Q61 76 69 63C89 69 80 51 57 38Z" fill="url(#foil)"/>
<path d="M39 84Q91 83 87 139Q72 102 39 84Z" fill="url(#gilt)"/>
<path d="M50 105L55 117L67 122L55 127L50 139L45 127L33 122L45 117Z" fill="#fff2bc"/>
"""

const MINI_TEXT := """
<circle cx="260" cy="29" r="16" fill="url(#foil)"/>
<path stroke="#fffce0" stroke-width="9" d="M61 29H214M104 307H196"/>
<path stroke="#925221" stroke-width="6" d="M48 345H252M62 361H238M91 377H209"/>
"""

static func print_card(tint: Color, portrait: Image = null, miniature := false) -> Texture2D:
	var enamel := '<linearGradient id="enamel" x1="0%" y1="0%" x2="100%" y2="80%">'
	enamel += '<stop stop-color="#%s"/><stop offset=".45" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient>' % [tint.darkened(.18).to_html(false),tint.to_html(false),tint.darkened(.47).to_html(false)]
	var detail := FRONT
	if portrait == null:
		detail = BACK
		for mirror in ["","translate(300 0) scale(-1 1)","translate(0 420) scale(1 -1)","translate(300 420) scale(-1 -1)"]:
			detail += '<g transform="'+mirror+'">'+CORNER+'</g>'
	elif miniature:
		detail += MINI_TEXT
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="300" height="420" viewBox="0 0 300 420">'
	svg += '<defs>'+GILT+enamel+'</defs><g stroke-linecap="round" stroke-linejoin="round">'+RIM+detail+'</g></svg>'
	var image := Image.new()
	var scale := 1.0 if miniature else 1.5
	if image.load_svg_from_string(svg,scale) != OK:
		push_error("Could not render the keepsake card.")
		return null
	if portrait:
		# A borderless illustration sits between the top title and element ribbon.
		var slot := Rect2i(18,53,264,240) if miniature else Rect2i(27,80,396,360)
		var artwork := portrait.get_region(Rect2i(0,0,portrait.get_width(),roundi(portrait.get_width()*10./11.)))
		artwork.resize(slot.size.x,slot.size.y,Image.INTERPOLATE_LANCZOS)
		image.blit_rect(artwork,Rect2i(Vector2i.ZERO,slot.size),slot.position)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
