#! /bin/bash
#
# the script installs the Percona DB server 8.4, when not yet installed
# see https://docs.percona.com/percona-server/8.4/
#
# Author: ...

#------------------------------------------------------------------------------
# Bash settings
#------------------------------------------------------------------------------

# Enable "Bash strict mode"
# set -o ...

#------------------------------------------------------------------------------
# Variables
#------------------------------------------------------------------------------

# Use these variabels in your scripting below; do not change them
readonly db_dir=/var/lib/percona
readonly db_ip=192.168.76.33
readonly db_root_password='D3@dW31ghtL0st!'
# Database normal user & pass
readonly db_user=exam_user
readonly db_password='R3@dD@t@b@s3'
# Database and table name
readonly db_name=examlist
readonly db_table=examlist_tbl

#------------------------------------------------------------------------------
# Functions
#------------------------------------------------------------------------------

# Set the SQL root password – needed when using rpm package
function set_db_root_password(){
  # Reload the mysql DB without grant tables, containing the password


  # Already set for you, this is not an exam on SQL:
  mysql --user=root <<_EOF_
    FLUSH PRIVILEGES;
    ALTER USER 'root'@'localhost' IDENTIFIED BY '${db_root_password}';
_EOF_

  # Reload the mysql DB with the new password

# Initialise a new database;
# add the first three users.
function init_DB_db() {
  local subnet
  # We presume a /24 subnet. Select the first 3 octets from the server IP-address
  subnet=$( .... )
  mysql --user=root --password="${db_root_password}" << _EOF_
  #2> /dev/null << _EOF_
    CREATE DATABASE IF NOT EXISTS ${db_name};
    CREATE USER IF NOT EXISTS '${db_user}'@'${subnet}.%' IDENTIFIED BY '${db_password}';
    GRANT ALL ON ${db_name}.* TO '${db_user}'@'${subnet}.%';
    FLUSH PRIVILEGES;
_EOF_

  mysql --host="${db_ip}" --user="${db_user}" --password="${db_password}" \
    "${db_name}" 2> /dev/null <<_EOF_

    CREATE TABLE IF NOT EXISTS ${db_table} (
      id int(5) NOT NULL AUTO_INCREMENT,
      name varchar(50) DEFAULT NULL,
      PRIMARY KEY(id)
    );
    REPLACE INTO ${db_table} (id,name) VALUES (1,"Bert");
    REPLACE INTO ${db_table} (id,name) VALUES (2,"Andy");
    REPLACE INTO ${db_table} (id,name) VALUES (3,"Martijn");
_EOF_
}

#------------------------------------------------------------------------------
# Provision server
#------------------------------------------------------------------------------

log "=== Installing DB server on ${HOSTNAME} ==="


log "SElinux from Enforce to Permissive"

log "Installing Percona server v8.4"

log "Set folder to ${db_dir}"
# create the folder if it doesn't exist; change the owner
if ...
# update the DB server config
sed ... /etc/my.cnf

log "Server to intnet IP-address"
# Make this command idempotent as well!
# What if the keyword might already be in the file, or not?
# Hint: check if the keyword bind-address already is present in my.cnf
# If not, add it first without a value
if ... /etc/my.cnf ; then
...
fi
sed ... /etc/my.cnf

log "Enable / restart service"

log "Allow mysql through firewall"

log "DB root password already set? If not, updating."
mysql --user=root --password=${db_root_password} -e 'QUIT' 
# can you use this mysql command to verify whether the password already has been set, or not?
#set_db_root_password

log "Initiate the database with 3 users."
init_DB_db

log "All set!"
