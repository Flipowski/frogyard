# Frogyard

Mobiel hop-spel. Een kikker springt tussen bladeren. Een cirkel rond de kikker (de radius) is tegelijk timer, leven en sprongbereik. Doelplatform: iPhone, met een webversie voor testers.

## Huidige fase: 1, grijs prototype

Doel: vaststellen of de radius-mechaniek leuk is. Alles bestaat uit grijze vormen.
Poort naar fase 2: 6 van 10 testers beginnen uit zichzelf aan een vijfde run.

Bouw in deze fase NIET: art, geluid, menu's (behalve start en game over), munten, skins, winkel, Game Center, advertenties, Android. Vraag het eerst als een taak daarop lijkt.

## Techniek

- Godot 4.8 stable. Binary: `/Applications/Godot.app/Contents/MacOS/Godot` (hieronder `$GODOT`).
- GDScript met statische types overal: `var r: float`, `func f(x: int) -> void`.
- Alleen Godot 4-API: `await` (geen `yield`), `instantiate()`, `@export`, `@onready`, `signal.connect(callable)`, `create_tween()`.
- Renderer: Compatibility. Portrait, basisresolutie 1080×1920, stretch mode `canvas_items`, aspect `expand`.
- Geen physics-engine voor spelregels: posities op een 2D-vlak, sprongen als berekende curves.
- Code, bestandsnamen, identifiers en commits in het Engels. Uitleg aan mij in het Nederlands.

## Structuur

```
config/   tuning.gd (Resource-klasse) + tuning.tres: alle spelwaarden
game/     spellogica, zo veel mogelijk zonder nodes (radius, generator, scoring)
scenes/   main.tscn, frog.tscn, leaf.tscn, hud.tscn
debug/    tuning-paneel
tools/    simulate.gd: headless botsimulatie
tests/    unit tests (GUT)
build/    exports, staat in .gitignore
```

Houd spellogica (`game/`) los van weergave, zodat de simulatie exact dezelfde code draait als het spel.

## Spelregels

Afstanden in schermbreedtes (W). De getallen zijn startwaarden, geen ontwerpbeslissingen.

1. De radius krimpt naar verhouding: `R *= exp(-k * dt)`, met k = 0.15 per seconde.
2. Tik op een blad binnen R en de kikker springt erheen. Bladeren buiten R zijn zichtbaar maar gedimd en niet aan te tikken.
3. Landing op een veilig blad: `R = min(R + gain, R_max)`. gain = 0.045 W, R_max = 0.6 W, start-R = 0.45 W.
4. Gebarsten blad: `R -= crack_loss` (0.13 W), maar levert bonuspunten op (start: +5). Aandeel gebarsten bladeren loopt op van 15% naar 30% met de afstand.
5. Een blad zinkt zodra de kikker het verlaat.
6. Na elke landing garandeert de generator minstens één veilig blad vooruit dat bereikbaar is met de radius die over 1,0 s nog over is.
7. Game over als R < R_min (0.08 W). Toon kort de oorzaak.
8. Score = afgelegde afstand vooruit plus bonuspunten. De camera volgt de kikker omhoog.
9. Moeilijkheid stijgt met de afstand via de bladeren (onderlinge afstand, grootte, aandeel bewegend en gebarsten), niet via k.

Evenwichtsradius: `R* = gain / (1 - exp(-k * T))`, met T = gemiddelde tijd per sprong. Gebruik dit om het effect van waarden te verklaren.

Nog open, niet zelf beslissen: mag een sprong buiten R en in het water eindigen? Power-ups? Revive?

## Tuning

- Elke spelwaarde staat in `config/tuning.tres`. Geen losse getallen in code.
- Debugpaneel met een slider per waarde. Aan/uit met toets `T` of met drie vingers tegelijk. Wijzigingen werken direct. Een knop kopieert de huidige waarden als tekst.
- Verander standaardwaarden alleen als ik erom vraag, en meld het als je het doet.

## Verifiëren

- Na elke wijziging aan spellogica: unit tests draaien, en daarna de simulatie:
  `$GODOT --headless --path . --script res://tools/simulate.gd -- --runs 2000 --seed 1`
- De simulatie speelt met drie bots: `camp` (dichtstbijzijnde veilige blad), `greedy` (verste veilige blad vooruit), `lookahead` (kijkt één sprong vooruit). Rapporteer per bot de mediaan, p10 en p90 van runduur en score, plus de kans om binnen 5 sprongen dood te gaan per radius-deciel.
- Bots spelen foutloos. Goede simulatiecijfers betekenen niet dat het spel leuk of goed gebalanceerd is.
- Visueel: start het spel via de Godot MCP-server en maak screenshots op 1080×1920. Controleer de log op fouten en waarschuwingen.

## Web-export

- Preset "Web", thread support uit (single-threaded), uitvoer naar `build/web/`:
  `$GODOT --headless --path . --export-release "Web" build/web/index.html`
- Op de Mac testen: `python3 -m http.server -d build/web 8000` en open `http://localhost:8000`.
- Op de iPhone testen via HTTPS (GitHub Pages), niet via het IP-adres van de Mac: sommige browserfuncties werken alleen in een beveiligde context.

## Werkwijze

- Kleine commits per werkend stuk.
- Twijfel over spelgevoel: maak het instelbaar in plaats van zelf te kiezen.