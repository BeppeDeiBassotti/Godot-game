"""Dove stanno nel paese gli indizi da guardare da vicino (ClueSpot, world/indizio.gd).

Ogni riga: id della cosa (lo stesso `ref` dell'indizio in tools/segreti/<abitante>.gd) →
dove sta. Quattro modi di dirlo:

  ("in", edificio, tipo di contenitore, quale)   dentro un mobile: si trova aprendolo
  ("a", edificio, (x, y, z), raggio)             un punto dell'edificio, coordinate del modello
  ("p", edificio, nome del punto, raggio)        un punto con un nome (letto, dentro, cantina…)
  ("m", (x, z), raggio)                          un punto del mondo, a terra

Un test (test_secret_catalog.gd) controlla che ogni indizio di tipo PLACE abbia qui il suo
posto e che qui non ci siano posti per indizi che non esistono.
"""

# la cantina di Ernesto: sotto la cucina, ci si arriva dalla porticina (coordinate del modello)
CANTINA_ERNESTO = (-1.9, -2.15, 0.3)

INDIZI: dict[str, tuple] = {
	# --- Bill ---
	"carta_d_identita_bill": ("m", "letto_bill", 1.2),
	"foto_di_un_ragazzo": ("in", "municipio", "comodino", 1),
	"lattina_alla_fermata": ("m", "panca_fermata", 1.3),
	"disegni_di_bill": ("m", "riparo_bill", 2.0),
	"briciole_di_toma": ("m", "riparo_bill", 2.0),
	# --- Chiara ---
	"lettera_del_provveditorato": ("in", "osteria", "credenza", 1),
	"bozze_del_margaro": ("in", "casa_maestra", "baule", 1),
	"scaffale_fiamma": ("p", "negozio", "dentro", 2.5),
	"registro_del_fondo": ("a", "municipio", (0.0, 0.0, -2.8), 1.2),  # la cattedra della scuola
	"lettere_di_minaccia": ("in", "casa_maestra", "comodino", 1),
	# --- Aldo ---
	"lettera_della_provincia": ("in", "municipio", "credenza", 2),  # l'archivio comunale
	"timbro_fatto_a_mano": ("a", "municipio", (3.95, 0.0, 1.2), 1.3),  # il banco dei timbri
	"ricevuta_dell_ordine": ("in", "municipio", "baule", 1),
	"diploma_col_sigillo_storto": ("p", "municipio", "dentro", 2.0),
	# --- Cuccurullo ---
	"registro_corretto": ("a", "caserma", (2.2, 0.0, 0.6), 1.2),  # la scrivania
	"sacchetto_leggero": ("in", "caserma", "credenza", 2),  # l'armadio dei reperti
	"foglio_di_trasferimento": ("in", "caserma", "credenza", 2),
	"lettere_a_mamma": ("in", "caserma", "comodino", 1),
	"carta_d_identita_appuntato": ("in", "caserma", "baule", 1),
	# --- Don Livio ---
	"lettera_da_buenos_aires": ("in", "casa_don_livio", "comodino", 1),
	"lettere_nel_breviario": ("a", "chiesa", (0.0, 0.2, -5.15), 1.2),  # sull'altare
	# --- Ernesto e la miniera ---
	"quaderno_delle_consegne": ("in", "municipio", "credenza", 2),
	"registro_trasferte": ("a", "municipio", (3.95, 0.0, 1.2), 1.3),
	"chiave_cancello_miniera": ("in", "municipio", "credenza", 2),
	"banconote_nella_busta": ("p", "chiesa", "dentro", 1.5),
	"cristallo_azzurro": ("p", "casa_ernesto", "cantina", 1.5),
	"foto_dei_larici": ("in", "casa_giulia", "comodino", 1),
	"latta_nel_pollaio": ("in", "casa_ernesto", "baule", 1),
	"spago_alla_fermata": ("m", "panca_fermata", 1.3),
	"puzza_di_chimica": ("p", "casa_ernesto", "dentro", 1.5),
	"disegno_di_michele": ("a", "municipio", (0.0, 0.0, -2.8), 2.5),
	"quaderno_del_nonno": ("in", "casa_giulia", "baule", 1),
	"alambicco": ("p", "casa_ernesto", "cantina", 1.5),
	"odore_in_cantina": ("p", "casa_ernesto", "cantina", 2.0),
	"bottiglie_senza_etichetta": ("a", "osteria", (2.125, 0.0, -3.15), 1.2),  # dietro il banco
	"patentino_con_la_croce": ("in", "casa_ernesto", "credenza", 1),
	# --- Gigi ---
	"foto_gigi_bambino": ("in", "casa_rosa", "comodino", 1),
	"riga_nel_quaderno": ("a", "negozio", (-1.1, 0.0, -2.5), 1.2),  # dietro il banco della Pina
	"paghero_di_gigi": ("a", "ambulatorio", (0.0, 0.0, -2.15), 1.2),  # la scrivania del dottore
	"cassa_che_non_torna": ("a", "osteria", (2.125, 0.0, -3.15), 1.2),
	"volantino_luigini": ("in", "casa_rosa", "baule", 1),
	"cilindro_in_soffitta": ("p", "casa_rosa", "letto", 2.0),
	# --- Rosa ---
	"moka_senza_caffe": ("a", "osteria", (-0.65, 0.0, -2.58), 1.2),  # la cucina dell'osteria
	"buste_incollate_due_volte": ("a", "osteria", (2.125, 0.0, -3.15), 1.2),
	"cartella_di_rosa": ("in", "ambulatorio", "credenza", 2),
	"pastiglie_nel_cassetto": ("in", "casa_rosa", "credenza", 1),
	"scatoloni_bertoldi": ("in", "osteria", "credenza", 1),  # la dispensa
	"ordine_nel_quaderno": ("a", "negozio", (-1.1, 0.0, -2.5), 1.2),
	# --- Giulia ---
	"capitoli_stampati": ("in", "casa_giulia", "comodino", 1),
	"ritaglio_viale_monza": ("in", "casa_giulia", "baule", 1),
	"lettere_dell_avvocato": ("in", "casa_giulia", "credenza", 1),
	# --- Ines ---
	"lista_di_nomi": ("in", "casa_ernesto", "baule", 1),
	"foto_di_nozze": ("in", "casa_ernesto", "baule", 1),
	"lettera_avvocato_genova": ("in", "osteria", "credenza", 1),
	"assegno_cesira": ("in", "casa_ernesto", "comodino", 1),
	"buste_cesira": ("a", "negozio", (-1.1, 0.0, -2.5), 1.5),
	"rivista_segnata": ("a", "casa_ernesto", (2.05, 0.0, -1.8), 1.3),  # in cucina
	# --- Ettore ---
	"lettera_del_cugino": ("in", "ambulatorio", "comodino", 1),
	"diploma_anno_sbagliato": ("a", "ambulatorio", (-1.95, 0.0, -0.95), 1.8),  # accanto al lettino
	"bara_nel_ripostiglio": ("a", "ambulatorio", (-2.4, 0.0, -2.4), 1.2),  # in fondo, dietro l'armadietto
	"ricevuta_pompe_funebri": ("in", "ambulatorio", "baule", 1),
	"mazzo_segnato": ("in", "ambulatorio", "credenza", 2),  # l'armadietto dei farmaci
	# --- Ottavio ---
	"quattro_collari": ("m", "stalla", 2.0),
	"sacco_di_lettere": ("m", "fienile", 1.3),
	"foglio_di_scarcerazione": ("in", "casa_ottavio", "baule", 1),
	"ritaglio_incendio": ("in", "casa_ernesto", "baule", 1),
	# --- Pina ---
	"due_quaderni": ("a", "negozio", (-1.1, 0.0, -2.5), 1.0),
	"somme_a_matita": ("a", "negozio", (-1.1, 0.0, -2.5), 1.5),
	"giacca_di_bruno": ("p", "negozio", "scala_su", 1.8),
	"orario_della_corriera": ("m", "fermata", 2.0),
	"schedina_incorniciata": ("in", "negozio", "credenza", 2),  # la dispensa del negozio
	"lettere_della_banca": ("in", "negozio", "comodino", 1),
	# --- Nino ---
	"disegno_papa_carabiniere": ("in", "negozio", "baule", 1),
	"carte_di_caramelle": ("a", "negozio", (0.4, 2.9, 2.6), 1.2),  # sotto il letto di Nino
	"dito_di_gesso": ("in", "negozio", "credenza", 1),
	"mano_incollata": ("a", "chiesa", (0.0, 0.2, -5.15), 2.5),
	# --- Tóni ---
	"cime_in_soffitta": ("in", "baita_margaro", "baule", 1),
	"canapaia_grande": ("m", "canapaia", 3.0),
	"toma_sul_sasso": ("m", "sasso_alpeggio", 1.8),
	"fede_sotto_il_larice": ("m", "larice_alpeggio", 1.2),
	# --- Michele ---
	# TODO(milestone 2): nella storia è "sotto il ponte"; il ponte arriva con la mappa nuova
	"latta_sotto_il_ponte": ("m", "carretto", 1.2),
	"quaderno_nel_banco": ("a", "municipio", (0.0, 0.0, -2.8), 1.2),
	"disegno_in_classe": ("a", "municipio", (0.0, 0.0, -2.8), 2.5),
	"matite_consumate": ("a", "casa_ernesto", (-0.2, 2.8, 1.85), 1.3),  # il letto di Michele
}


def scrivi(sc, where: dict, world, mondo: dict, contenitori: dict, script: str) -> None:
	"""Mette un ClueSpot per riga sotto il nodo Indizi. `world(edificio, locale)` porta un
	punto del modello nel mondo; `mondo` sono i punti con un nome fuori dagli edifici
	(nome → (x, y, z)); `contenitori` dice l'id del mobile ((edificio, tipo, quale) → id)."""
	for thing, row in INDIZI.items():
		inside = ""
		radius = 0.0
		if row[0] == "in":
			_k, building, kind, nth = row
			inside = contenitori[(building, kind, nth)]
			x, y, z = contenitori[("@pos", inside)]
		elif row[0] == "a":
			_k, building, local, radius = row
			x, y, z = world(building, local)
		elif row[0] == "p":
			_k, building, point, radius = row
			local = CANTINA_ERNESTO if point == "cantina" else where[building][3][point]
			x, y, z = world(building, local)
		else:
			_k, point, radius = row
			x, y, z = mondo[point]
		lines = [
			f'[node name="{thing}" type="Marker3D" parent="Indizi"]',
			f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x:.3f}, {y:.3f}, {z:.3f})",
			f'script = ExtResource("{script}")',
			f'thing = &"{thing}"',
		]
		if inside:
			lines.append(f'inside = &"{inside}"')
		else:
			lines.append(f"radius = {radius}")
		sc.node("\n".join(lines))
