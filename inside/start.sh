#!/bin/bash

#
# Финальный этап запуска контейнера
#

DOCK_USER=$1
SSH_AUTH_SOCK=$2
DOCK_PORTS=$3

echo -e "\n" >> /etc/environment

if [ -n "$SSH_AUTH_SOCK" ]; then
    echo "export SSH_AUTH_SOCK=/ssh-agent" >> /etc/environment
fi

echo "export DOCK_PORTS='$DOCK_PORTS'" >> /etc/environment

service ssh start

