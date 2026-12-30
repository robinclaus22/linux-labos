#!/bin/bash
#
# Nice DB: the script offers options to populate and ask questions to a table 
# on the installed DB server/daemon.
#
# Author: Robin Claus

# Stop het script bij een onbestaande variabele

set -euo pipefail

### Algemene variabelen worden eerst gedefinieerd
readonly db_ip=192.168.76.33
# Database normal user & pass
readonly db_user=exam_user
readonly db_password='R3@dD@t@b@s3'
# Database and table name
readonly db_name=examlist
readonly db_table=examlist_tbl
### Input file
namesfile=voornamen.list

#------------------------------------------------------------------------------
# # Usage Functions
#------------------------------------------------------------------------------

# Usage: check_package PACKAGE...
#   nodige packages worden automatisch geïnstalleerd, indien ze nog niet aanwezig zijn 
#   (en dit zowel voor debian als voor redhat systemen). 
check_package() {
  # Deterimine the package manager and set $packtool to the appropriate
  # installation command
  local packtool=""
  if command -v apt &>/dev/null; then
    packtool="apt"
  elif command -v dnf &>/dev/null; then
    packtool="dnf"
  else
    echo "No package manager found, exiting" >&2
    exit 1
  fi

  # Installeer alle pakketten die als argument aan deze functie zijn meegegeven,
  # met het hierboven bepaalde installatiecommando. Onderdruk alle output.
  local pkg
  for pkg in "$@"; do
    if command -v "${pkg}" &>/dev/null; then
      continue
    fi

    if [ "${packtool}" = "apt" ]; then
      if ! dpkg -s "${pkg}" &>/dev/null; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq &>/dev/null
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${pkg}" &>/dev/null
      fi
    elif [ "${packtool}" = "dnf" ]; then
      if ! rpm -q "${pkg}" &>/dev/null; then
        sudo dnf -y install "${pkg}" &>/dev/null
      fi
    fi
  done
}

# De functie neemt een naam als input ($1), en voegt deze toe aan de SQL tabel.
# De naam wordt steeds omgezet in lower-case, en dan 'capitalized', gezien het een voornaam is.
function add_sql_entry {
  local raw_name="${1}"
  local lower_name="${raw_name,,}"
  local formatted_name="${lower_name^}"

  mysql --skip-ssl --host="${db_ip}" --user="${db_user}" --password="${db_password}" "${db_name}" \
    --execute="INSERT INTO ${db_table} (name) VALUES ('${formatted_name}');"

  echo "Added ${formatted_name}"
  echo "Vandaag is het $(date +%F)."
  cowsay -f hellokitty ${formatted_name}
}

# Zoek een naam in de DB table - geef enkel het resultaat weer.
# Deze fancy lookup geeft eerst een newline, de datum, 
# en dan het resultaat tekstballon van Hello Kitty
# Indien er geen resultaat in de DB gevonden wordt, geef je 'Not Found' weer 
# met een 'Darth Vader like' koe. 
# Hint: cowsay
function fancy_lookup {
  local Name="${1}"
  local found_name

  # De SQL string levert je wat je zoekt, maar gebruik het resultaat om je functie uit te werken.
  found_name=$(mysql --skip-ssl --batch --skip-column-names \
    --host="${db_ip}" --user="${db_user}" --password="${db_password}" "${db_name}" \
    --execute="SELECT name FROM ${db_table} WHERE LOWER(name) = LOWER('${Name}') LIMIT 1;") 

  if [ -n "${found_name}" ]; then
    echo ""
    echo "Vandaag is het $(date +%F)."
    cowsay -f hellokitty "${found_name}"
  else
    echo ""
    echo "Vandaag is het $(date +%F)."
    echo "Not Found" | cowsay -f vader
  fi
}

# De short lookup geeft enkel de naam weer in 'digital figlet' letters.
# Je hoeft niet na te gaan of een naam voorkomt of niet.
# Hint: man figlet
function short_lookup {
  local Name="${1}"
  local found_name

  found_name=$(mysql --skip-ssl --batch --skip-column-names \
    --host="${db_ip}" --user="${db_user}" --password="${db_password}" "${db_name}" \
    --execute="SELECT name FROM ${db_table} WHERE LOWER(name) = LOWER('${Name}') LIMIT 1;") 

    if [ -n "${found_name}" ]; then
      figlet -f digital "${found_name}"
    fi
}

# Gebruik de bovengaande functie om N aantal records toe te voegen aan het 
# opgegeven domain. De lijst met namen is opnieuw een globale variabele.
# Bemerk: werken met een tempfile is slechts één mogelijkheid.
# Een oplossing met een array van namen is een andere.
function generate_entries {
  local Number="${1}"
  local tempfile

  tempfile=$(mktemp)
  shuf -n "${Number}" "${namesfile}" > "${tempfile}"

  local Name=""
  while IFS= read -r Name ; do
    if [ -n "${Name}" ]; then
      add_sql_entry "${Name}"
    fi
  done < "${tempfile}"
  
  rm -f "${tempfile}"
}

# Deze functie neemt als input een (hoofd)letter;
# de namenlijst is opnieuw een globale variabele.
# Alle namen beginnend met de letter worden (short) opgezocht
function range_lookup() {
  local letter="${1}"
  local upper_letter="${letter^^}"
  local name

  while IFS= read -r name; do
    if [ -z "${name}" ]; then
      continue
    fi
    if [[ "${name^^}" == "${upper_letter}"* ]]; then
      echo "Looking up ${name}"
      short_lookup "${name}"
    fi
  done < "${namesfile}"
}

#------------------------------------------------------------------------------
# # Main - Voer de opeenvolgende taken uit
#------------------------------------------------------------------------------

# Ga na of er argumenten zijn of niet; zoniet onderbreek je het script.
if [ "$#" -lt 1 ]; then
  echo "Script wordt gestopt - er wordt minstens één parameter verwacht."
  exit 1
fi

# Installeer de packages die nodig zijn voor dit script.
check_package cowsay figlet default-mysql-client

if [ ! -f "${namesfile}" ]; then
  wget -q -O "${namesfile}" "http://157.193.215.171/voornamen.list"
fi

# Controleer met een 'case'-instructie of de positionele parameters
# overeenkomen met een van de opties die het script begrijpt.
case "${1}" in
  -a | --add)
    if [ "$#" -lt 2 ]; then
      echo "Gebruik: $0 -a <naam>" >&2
      exit 1
    fi
    add_sql_entry "${2}"
    ;;

  -s | --short)
    if [ "$#" -lt 2 ]; then
      echo "Gebruik: $0 -s <naam>" >&2
      exit 1
    fi
    short_lookup "${2}"
    ;;

  -g | --gen)
    if [ "$#" -lt 2 ]; then
      echo "Gebruik: $0 -g <aantal>" >&2
      exit 1
    fi
    generate_entries "${2}"
    ;;

  -r | --range)
    if [ "$#" -lt 2 ]; then
      echo "Gebruik: $0 -r <letter>" >&2
      exit 1
    fi
    range_lookup "${2}"
    ;;

  *)
    fancy_lookup "${1}"
    ;;
esac

# Einde script
