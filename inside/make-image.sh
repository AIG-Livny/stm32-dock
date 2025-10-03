#!/bin/bash

set -e

DOCK_USER=$1
DOCK_PASS=$2
DOCK_UID=$3
DOCK_GID=$4
VSCODE_COMMIT=$5

# Локальный репозиторий, если он есть
if [ -d "$INSIDE_PATH/localrepo" ]; then
  echo "deb [trusted=yes] file:$INSIDE_PATH/localrepo ./" > /etc/apt/sources.list.d/00-local.list
fi

# Зеркала
ln -s $INSIDE_PATH/*.list /etc/apt/sources.list.d/

apt update
DEBIAN_FRONTEND=noninteractive apt install -yqq $(cat $INSIDE_PATH/packages-list.txt)

# Ключи ssh сервера
cp $INSIDE_PATH/ssh/* /etc/ssh/
chmod 600 /etc/ssh/ssh_host*
chmod 644 /etc/ssh/ssh_host*.pub

# Настройки ssh клиента
mkdir -p ~/.ssh
ln -s /inside/ssh-client-config ~/.ssh/config

# Переменные окружения
ln -sf $INSIDE_PATH/environment /etc/environment
source /etc/environment

## Настройка пользователя

# Удалим стандартного пользователя
if id -u ubuntu >/dev/null 2>&1; then
  userdel -r ubuntu
fi

groupadd -g $DOCK_GID $DOCK_USER
useradd -u $DOCK_UID -g $DOCK_GID -m -s /bin/bash -G $DOCK_USER,sudo $DOCK_USER
echo "$DOCK_USER:$DOCK_PASS" | chpasswd
touch /home/$DOCK_USER/.hushlogin

# Конфиги
ln -s $INSIDE_PATH/.gitconfig /home/$DOCK_USER/

echo 'cd $APP_SRC_PATH' >> /home/$DOCK_USER/.bashrc
echo "export USER=$DOCK_USER" >> /home/$DOCK_USER/.bashrc
echo 'print-logon-message' >> /home/$DOCK_USER/.bashrc

sudo -u $DOCK_USER pip install mapyr

# VSCode server
if [[ -n "$VSCODE_COMMIT" ]]; then
  mkdir -p /home/$DOCK_USER/.vscode-server/cli/servers/Stable-$VSCODE_COMMIT/server
  curl -L https://update.code.visualstudio.com/commit:$VSCODE_COMMIT/server-linux-x64/stable --output server.tar.gz
  curl -L https://update.code.visualstudio.com/commit:$VSCODE_COMMIT/cli-alpine-x64/stable --output cli.tar.gz

  tar xzf server.tar.gz
  mv vscode-server-linux-x64/* /home/$DOCK_USER/.vscode-server/cli/servers/Stable-$VSCODE_COMMIT/server/
  rm -rf vscode-server-linux-x64/
  rm server.tar.gz

  tar xzf cli.tar.gz
  mv code /home/$DOCK_USER/.vscode-server/code-$VSCODE_COMMIT
  rm cli.tar.gz

  EXT_LIST_FILE="$INSIDE_PATH/vscode-extensions-list.txt"

  chown -R $DOCK_USER /home/$DOCK_USER/.vscode-server

  while IFS= read -r extension_id; do
    sudo -u $DOCK_USER /home/$DOCK_USER/.vscode-server/cli/servers/Stable-$VSCODE_COMMIT/server/bin/code-server --install-extension "$extension_id"

    if [[ $? -ne 0 ]]; then
        echo "Произошла ошибка при установке $extension_id"
    fi
  done < "$EXT_LIST_FILE"

fi

# Права на файлы передаём пользователю
chown -R $DOCK_USER /home/$DOCK_USER
