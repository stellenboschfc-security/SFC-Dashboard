# Dashboard zelf live zetten (Mac)

Normaal zet Claude elke wijziging zelf live en controleert daarna de site. Dit
script is alleen de reserve-route vanaf je Mac.

Met één commando zet je het dashboard op GitHub (main en site) en wacht je tot
https://stellenboschfc-security.github.io/SFC-Dashboard/ de nieuwe versie toont.
Sinds 6 dec 2026 is er geen versleuteling meer: iedereen logt in met een eigen
account, dus `index.html` is gewoon het dashboard zelf.

## 1. Eenmalig installeren

Open **Terminal** (Cmd+Spatie, typ "Terminal") en plak deze regels één voor één.

1. Homebrew (installatieprogramma voor Mac-tools). Volg wat het op het scherm zegt,
   ook de twee regels die het aan het eind laat zien ("Next steps"):

   ```
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

2. git en de GitHub-tool:

   ```
   brew install git gh
   ```

3. Inloggen bij GitHub (kies: GitHub.com, HTTPS, "Login with a web browser"):

   ```
   gh auth login
   gh auth setup-git
   ```

4. De repo op je Mac zetten (komt in je thuismap, map `SFC-Dashboard`):

   ```
   cd ~ && git clone https://github.com/stellenboschfc-security/SFC-Dashboard.git
   ```

5. Handig: een kort commando `sfc` maken:

   ```
   echo "alias sfc='~/SFC-Dashboard/publiceer.sh'" >> ~/.zshrc && source ~/.zshrc
   ```

6. Geef Claude toegang tot de map `SFC-Dashboard` als daarom gevraagd wordt.
   Claude zet daar dan na elke wijziging de nieuwe `dashboard-bron.html` neer.

## 2. Publiceren (elke keer)

Als Claude zegt dat de nieuwe versie klaarstaat:

```
sfc "korte omschrijving"
```

(zonder alias: `cd ~/SFC-Dashboard && ./publiceer.sh "korte omschrijving"`)

Het script loopt 6 stappen door en eindigt met:

- **groen "OK: de nieuwe versie staat live"**: klaar, ververs je browser.
- **"Geen wijzigingen"**: wat er live staat is al de nieuwste versie.
- **rood "STOP: ..."**: er is niets gepubliceerd; de regel zegt waarom.
  Plak de rode tekst in de chat bij Claude.

## Handig om te weten

- Het script stopt als er losse wijzigingen in de map staan, als de bron het
  inloggen mist, of als de bron niet compleet lijkt.
