#!/bin/bash
#
# the script installs the Percona DB server 8.4, when not yet installed
# see https://docs.percona.com/percona-server/8.4/
#
# Author: Robin Claus

#------------------------------------------------------------------------------
# Bash settings
#------------------------------------------------------------------------------

# Enable "Bash strict mode"
set -euo pipefail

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
# Helper functions
#------------------------------------------------------------------------------
# Three levels of logging are provided: log (for messages you always want to
# see), debug (for debug output that you only want to see if specified), and
# error (obviously, for error messages).

# Usage: log [ARG]...
#
# Prints all arguments on the standard error stream
log() {
  printf '\e[0;33m[LOG]  %s\e[0m\n' "${*}"
}

# Usage: debug [ARG]...
#
# Prints all arguments on the standard error stream
debug() {
  if [ "${debug_output}" = 'yes' ]; then
    printf '\e[0;36m[DBG] %s\e[0m\n' "${*}"
  fi
}

# Usage: error [ARG]...
#
# Prints all arguments on the standard error stream
error() {
  printf '\e[0;31m[ERR] %s\e[0m\n' "${*}" 1>&2
}

#------------------------------------------------------------------------------
# Functions
#------------------------------------------------------------------------------

# Set the SQL root password – needed when using rpm package
function set_db_root_password(){
  # Reload the mysql DB without grant tables, containing the password
  systemctl stop mysqld
  systemctl set-environment MYSQLD_OPTS="--skip-grant-tables"
  systemctl start mysqld

  # Already set for you, this is not an exam on SQL:
  mysql --user=root <<_EOF_
    FLUSH PRIVILEGES;
    ALTER USER 'root'@'localhost' IDENTIFIED BY '${db_root_password}';
_EOF_

  # Reload the mysql DB with the new password
  systemctl stop mysqld
  systemctl unset-environment MYSQLD_OPTS
  systemctl start mysqld
}

# Initialise a new database;
# add the first three users.
function init_DB_db() {
  local subnet
  # We presume a /24 subnet. Select the first 3 octets from the server IP-address
  subnet=$(echo "${db_ip}" | cut -d. -f1-3)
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

if [ -f /vagrant/provisioning/common.sh ]; then
  source /vagrant/provisioning/common.sh
elif ! declare -f log &>/dev/null; then
  log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
  }
fi

log "=== Installing DB server on ${HOSTNAME} ==="

log "SElinux from Enforce to Permissive"
setenforce 0 || true
sed -i 's/^SELINUX=.*/SELINUX=permissive/' /etc/selinux/config


log "Installing Percona server v8.4"

if ! rpm -q percona-server-server &>/dev/null; then
  dnf install -y https://repo.percona.com/yum/percona-release-latest.noarch.rpm
  percona-release enable-only ps-84-lts release
  dnf install -y percona-server-server
fi

log "Set folder to ${db_dir}"
# create the folder if it doesn't exist; change the owner
if [ ! -d "${db_dir}" ]; then
  mkdir -p "${db_dir}"
fi
chown -R mysql:mysql "${db_dir}"

# update the DB server config
sed -i "s|^datadir=.*|datadir=${db_dir}|" /etc/my.cnf

log "Server to intnet IP-address"
# Make this command idempotent as well!
# What if the keyword might already be in the file, or not?
# Hint: check if the keyword bind-address already is present in my.cnf
# If not, add it first without a value
if ! grep -qE '^\s*bind-address\b' /etc/my.cnf ; then
  echo "bind-address=" >> /etc/my.cnf
fi
sed -i "s|^\s*bind-address\s*=.*|bind-address=${db_ip}|" /etc/my.cnf

log "Enable / restart service"

systemctl enable --now mysqld
systemctl restart mysqld

log "Allow mysql through firewall"

firewall-cmd --add-service=mysql --permanent
firewall-cmd --reload

log "DB root password already set? If not, updating."
if ! mysql --user=root --password=${db_root_password} -e 'QUIT' &>/dev/null; then
  set_db_root_password
fi
# can you use this mysql command to verify whether the password already has been set, or not?
#set_db_root_password

log "Initiate the database with 3 users."
init_DB_db

log "All set!"
