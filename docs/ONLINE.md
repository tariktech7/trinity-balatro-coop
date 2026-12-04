# Online-Koop: Entscheidung und Umsetzungsplan

Stand: 4. Dezember 2026. Der aktuelle Stand ist **LAN im selben Netzwerk**.
Online-Koop über das Internet ist noch nicht implementiert. Dieses Dokument
hält fest, welche Lösung dafür gebaut wird und warum.

## Kurzfassung

- **Empfehlung: eigener Relay-Server.** Host und Gast bauen jeweils eine
  ausgehende TCP-Verbindung zum Relay auf. Der Relay paart beide über den
  sechsstelligen Lobby-Code und leitet die bereits vorhandenen Frames
  unverändert weiter.
- **Kein reines Peer-to-Peer ohne Server.** Mobilfunk, CGNAT und die meisten
  Heimrouter verhindern eingehende Verbindungen. STUN hilft nur bei manchen
  NATs; TURN ist am Ende auch ein Relay. Ein eigener Relay ist einfacher,
  debugbar und funktioniert auch im Mobilfunknetz.
- **Der Host bleibt autoritativ.** Der Relay speichert keine Spielstände und
  keine Konten. Er leitet die Frames weiter und kann als Vermittler den
  Klartext sehen; TLS schützt nur die Strecke. Ein eigener Relay oder
  Ende-zu-Ende-Verschlüsselung ist deshalb eine Vertrauensentscheidung.
- **Der Relay ist selbst hostbar:** ein kleiner Dienst auf einem VPS, einem
  Heimserver mit Portfreigabe oder einem Root-Server. Kein Steam, kein
  Apple-/Google-Konto und keine Spieledateien auf dem Server.

## Warum nicht direktes P2P?

Das LAN-Modul nutzt heute zwei Dinge:

1. UDP-Broadcast, damit der Gast den Host im lokalen Netz findet.
2. Eine direkte TCP-Verbindung zum Host auf Port 47830.

Im Internet fehlt der Broadcast; der Host ist ohne Portfreigabe nicht
erreichbar. Mit dem vorhandenen `host`-Feld kann der Gast direkt zu einer
öffentlichen IP oder einem DNS-Namen verbinden, sobald die Portfreigabe steht.
Das ist eine Übergangslösung: pro Router manuell, hinter CGNAT unmöglich und
auf dem iPhone kein zumutbarer Weg. Ein Relay dreht die Richtung um: Beide
Seiten verbinden sich **nach außen**, der Relay vermittelt.

Tailscale/ZeroTier sind ebenfalls eine Übergangslösung, aber sie leiten
LAN-Broadcasts in der Regel nicht weiter. Mit dem `host`-Feld lässt sich die
VPN-Adresse des Hosts direkt eintragen; der Relay bleibt für CGNAT und
gemeinsame öffentliche Räume der einfachere Weg.

## Zielarchitektur

```text
  Host (iPhone/PC)                Relay (VPS/Heimserver)              Gast
  ┌───────────────┐            ┌────────────────────────┐        ┌───────────────┐
  │ TRINITY       │  TCP out   │  Raum "ABC123"         │  TCP   │ TRINITY       │
  │ Relay-Client  │ ─────────► │  Host-Socket           │ ◄───── │ Relay-Client  │
  │               │            │  Gast-Socket           │        │               │
  │ Host-Logik    │ ◄────────► │  Bytes werden gepaart  │ ◄────► │ Gast-Logik    │
  └───────────────┘            └────────────────────────┘        └───────────────┘
```

Der Relay ist **protokollarm**. Er versteht nur den Beitritt:

| Richtung | Nachricht | Zweck |
| --- | --- | --- |
| Host → Relay | `relay-host` mit Code, Spieler-ID, Token, Fingerprint, Name | Raum reservieren, auf Gast warten |
| Gast → Relay | `relay-join` mit Code | Raum suchen und mit dem Host paaren |
| Relay → Gast | `relay-host-info` mit Host-ID, Token, Fingerprint, Name | dieselben Lobbydaten wie bei der LAN-Discovery |
| Relay → beide | `relay-paired` | ab jetzt werden alle Bytes transparent weitergeleitet |

Danach sprechen Host und Gast genau das heutige Protokoll: `hello`, `welcome`,
`{from,to,msg}`. Der Relay muss keine Nachrichten parsen. Dadurch bleiben
Host-Autorität, Lobby-Token und die bestehenden Prüfungen unverändert.

### Einordnung im Code

- `Trinity/net/lan.lua` bleibt der LAN-Transport und die Fassade
  (`TRINITY.STEAMNET`).
- Ein neues `Trinity/net/relay.lua` bekommt dieselbe Fassade und nutzt die
  vorhandene Frame-Logik. `net/steam.lua` wählt zwischen Steam, LAN und Relay.
- `lan.json` bekommt optionale Relay-Felder, z. B.
  `"relay_host": "relay.example.net"`, `"relay_port": 47840`.
  Ohne diese Felder bleibt alles wie heute.
- Die Lobby-UI bleibt unverändert: Host zeigt den Code, Gast gibt ihn ein.
  Der einzige Unterschied ist, wohin die Verbindung aufgebaut wird.
- **Integrationstellen, die sonst leicht vergessen werden:** `T.fingerprint()`
  in `session.lua` muss `net/relay.lua` mit hashen, sonst melden Host und Gast
  einen falschen Versionskonflikt. `lobby_capacity()` wird für den MVP auf 2
  begrenzt. Die Handover-Sperre (`kind == 'lan'`) muss auch `relay` abdecken;
  ein Handover über einen einzelnen Relay-Socket ist nicht möglich.
- Der Relay wird **nicht** in die Mod gebündelt. Er ist ein separates,
  selbst betriebenes Programm.

## Relay-Server

Minimaler Umfang für den ersten Online-Test:

- ein TCP-Port, z. B. 47840, erreichbar über DNS oder IP;
- Räume nach sechsstelligem Code, ein Host und zunächst **ein Gast** pro Raum;
- Timeout für wartende Hosts und Gäste (z. B. 120 s), harte Obergrenze für
  Räume und Verbindungen;
- keine Persistenz, keine Spielinhalte, keine Konten;
- Logs nur mit Zeitpunkt, Raum-Code-Hash und Verbindungsereignissen, keine
  Nachrichteninhalte;
- optional TLS (z. B. über Caddy/nginx) oder ein Tunnel, damit der Relay nicht
  im Klartext im Internet steht.

Betrieb: systemd-Unit oder Docker-Container, Portfreigabe nur für den
Relay-Port. Der Relay braucht keine eingehenden Verbindungen zum Host; der Host
verbindet sich von zu Hause oder aus dem Mobilfunknetz nach außen.

## Mehr als zwei Spieler

Die aktuelle LAN-Lobby kann mehrere Gäste über einen Host-Socket bedienen. Ein
einzelner Relay-Socket kann das nicht ohne Weiteres, weil alle Gäste durch
dieselbe Leitung kommen. Zwei Optionen:

1. **MVP:** ein Gast pro Raum. Für den ersten Online-Test ausreichend; der
   Relay bleibt sehr einfach.
2. **Vollausbau:** Der Relay multiplexet Gäste über Nachrichten mit
   Verbindungs-ID, oder der Host öffnet pro Gast eine eigene Relay-Verbindung.
   Dafür bekommt der Relay eine kleine, getestete Rahmen-Schicht. Das ist der
   Schritt nach dem MVP, nicht der erste.

## Sicherheit und Missbrauch

- Der Lobby-Code ist kein Passwort. Der Relay sollte zusätzlich ein
  Host-Token prüfen, das nur der Host kennt, und Räume nach mehreren
  Fehlversuchen drosseln.
- Der Host prüft weiterhin Token und Fingerprint aus der Lobby; der Relay
  ersetzt diese Prüfung nicht.
- Der Relay darf keine Spielernamen oder Nachrichten in Logs schreiben.
- Ein Relay ist ein Vertrauenspunkt: Er kann Frames sehen und verändern. Nur
  einen eigenen oder vertrauenswürdigen Relay verwenden; für öffentliche Räume
  kommt Ende-zu-Ende-Verschlüsselung oder ein authentifizierter Tunnel dazu.
  Der Host bleibt für die Spielregeln autoritativ, aber der Relay kann den
  Verkehr beobachten.
- Für den Anfang reicht ein privater Relay mit einer kleinen, bekannten
  Spielergruppe. Öffentliche Räume brauchen Rate-Limits und Abuse-Schutz.

## Umsetzungsschritte

1. **Relay-Prototyp** (Python oder Node, ein TCP-Port, Räume, ein Gast):
   lokal mit zwei Clients testen, inklusive Timeout, doppeltem Code und
   Verbindungsabbruch.
2. **Client-Transport** `net/relay.lua`: dieselbe Fassade wie `lan.lua`,
   Konfiguration über `lan.json`, Auswahl in `net/steam.lua`.
3. **Native Tests**: Relay-Handshake, Host/Gast-Rollen, Nachrichten in beide
   Richtungen, Abbruch, doppelter Raum, Zeitüberschreitung. Die bestehenden
   191 Prüfungen müssen grün bleiben.
4. **Zwei echte Clients** über einen Relay im Internet, danach ein
   iPhone-/Android-Gerät. Erst dieser Test zählt als Online-Abnahme.
5. **Mehrspieler-Multiplexing** und TLS/Rate-Limits, falls der MVP stabil ist.
6. **Dokumentation**: Relay-Betrieb, Ports, Firewall, Datenschutz und
   Fehlerbehebung.

## Was heute schon geht

- LAN im selben WLAN/Hotspot, inklusive Code-Erkennung und Gast-Relay.
- **Direkt zu Host-IP (unicast):** Der Gast trägt `"host": "192.168.1.42"` in
  `Trinity/lan.json` ein und verbindet sich per TCP. Das umgeht iOS' fehlende
  Multicast-Entitlement und funktioniert auch über eine Portfreigabe zum Host.
  Der Host bleibt erreichbar, solange TCP 47830 zu ihm durchkommt.
- Der iOS-Build enthält den Lovely-Modloader; TRINITY und Steamodded werden
  nach der Installation in `Documents/game/Mods` kopiert.
- Ein Relay ist noch nicht implementiert. Er bleibt der nächste Schritt für
  CGNAT und Mobilfunk, wo eine Portfreigabe nicht möglich ist.
