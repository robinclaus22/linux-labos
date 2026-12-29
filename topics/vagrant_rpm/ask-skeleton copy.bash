#!/bin/bash
#
# Nice DB: the script offers options to populate and ask questions to a table 
# on the installed DB server/daemon.
#
# Author: ...

# Stop het script bij een onbestaande variabele


### Algemene variabelen worden eerst gedefinieerd
readonly db_IP=
# Database root password
readonly db_root_password='...'
# Database normal user & pass
readonly db_user=exam_user
readonly db_password='...'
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
  which apt &> /dev/null && packtool=apt
  which dnf &> /dev/null && packtool=dnf
  if [ "${packtool}" == "" ] ; then
    echo "No package manager found, exiting" >&2
    exit 1
  fi

  # Installeer alle pakketten die als argument aan deze functie zijn meegegeven,
  # met het hierboven bepaalde installatiecommando. Onderdruk alle output.
  while [ "$#" -gt 0 ]; do
    sudo "${packtool}" -y install "${1}" &> /dev/null
    shift
  done
}


# De functie neemt een naam als input ($1), en voegt deze toe aan de SQL tabel.
# De naam wordt steeds omgezet in lower-case, en dan 'capitalized', gezien het een voornaam is.
function add_sql_entry {

  mysql --skip-ssl --host="${db_ip}" --user="${db_user}" --password="${db_password}" "${db_name}"\
    --execute="INSERT INTO ${db_table} (name) VALUES ('...');"

  echo "Added ..."
}

# Zoek een naam in de DB table - geef enkel het resultaat weer.
# Deze fancy lookup geeft eerst een newline, de datum, 
# en dan het resultaat tekstballon van Hello Kitty
# Indien er geen resultaat in de DB gevonden wordt, geef je 'Not Found' weer 
# met een 'Darth Vader like' koe. 
# Hint: cowsay
function fancy_lookup {
  local Name="${1}"

  # De SQL string levert je wat je zoekt, maar gebruik het resultaat om je functie uit te werken.
  mysql --skip-ssl --host="${db_ip}" --user="${db_user}" --password="${db_password}" "${db_name}" \
    --execute="SELECT name FROM ${db_table} WHERE name LIKE '${Name}';" 
}

# De short lookup geeft enkel de naam weer in 'digital figlet' letters.
# Je hoeft niet na te gaan of een naam voorkomt of niet.
# Hint: man figlet
function short_lookup {
  local Name="${1}"

  mysql --skip-ssl --host="${db_ip}" --user="${db_user}" --password="${db_password}" "${db_name}" \
    --execute="SELECT name FROM ${db_table} WHERE name LIKE '${Name}';" 
}

# Gebruik de bovengaande functie om N aantal records toe te voegen aan het 
# opgegeven domain. De lijst met namen is opnieuw een globale variabele.
# Bemerk: werken met een tempfile is slechts één mogelijkheid.
# Een oplossing met een array van namen is een andere.
function generate_entries {
  local Number="${1}"
  local tempfile
  tempfile=$(mktemp)

  ... maak een subset in een tijdelijk bestand  > "${tempfile}"

  local Name=""
  while read -r Name ; do

	...

  done < "${tempfile}"
  
  rm "${tempfile}"

}

# Deze functie neemt als input een (hoofd)letter;
# de namenlijst is opnieuw een globale variabele.
# Alle namen beginnend met de letter worden (short) opgezocht
function ... {

  ... Hergebruik wat je schreef voor de functie "generate_entries"

}


#------------------------------------------------------------------------------
# # Main - Voer de opeenvolgende taken uit
#------------------------------------------------------------------------------

# Installeer de packages die nodig zijn voor dit script.
check_package ... 

# Ga na of er argumenten zijn of niet; zoniet onderbreek je het script.
if 

  exit 1
fi

# Controleer met een 'case'-instructie of de positionele parameters
# overeenkomen met een van de opties die het script begrijpt.
case "${1}" in
 -a)
 
  ;;
  )
 
  ;;
esac

# Einde script
