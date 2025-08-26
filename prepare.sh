#!/bin/sh
# Script completo para preparação do Linux From Scratch (LFS)
# Inclui criação de usuário, diretórios, download de pacotes e verificação de integridade
# Compatível com POSIX sh

# -------------------------------
# 1. Definir variáveis
# -------------------------------
LFS="/mnt/lfs"
LFS_TGT="$(uname -m)-lfs-linux-gnu"
export LFS LFS_TGT
export LC_ALL=POSIX
export PATH="/tools/bin:/bin:/usr/bin"

# -------------------------------
# 2. Verificar se está executando como root
# -------------------------------
if [ "$(id -u)" -ne 0 ]; then
    echo "Este script deve ser executado como root."
    exit 1
fi

# -------------------------------
# 3. Criar grupo e usuário lfs
# -------------------------------
echo "Criando grupo e usuário lfs..."
if ! getent group lfs >/dev/null; then
    groupadd lfs || { echo "Erro criando grupo lfs"; exit 1; }
fi

if ! id -u lfs >/dev/null 2>&1; then
    useradd -s /bin/bash -g lfs -m -k /dev/null lfs || {
        echo "Erro criando usuário lfs"
        exit 1
    }
fi
echo "Usuário e grupo lfs criados com sucesso."

# -------------------------------
# 4. Criar diretórios necessários
# -------------------------------
echo "Criando diretórios LFS..."
for dir in $LFS/{bin,boot,etc,home,lib,lib64,mnt,opt,sbin,srv,tmp,usr,var} \
           $LFS/usr/{bin,include,lib,sbin,src} \
           $LFS/var/{log,mail,spool}; do
    mkdir -p "$dir" || { echo "Erro criando $dir"; exit 1; }
done
echo "Diretórios criados com sucesso."

# -------------------------------
# 5. Criar diretório tools
# -------------------------------
TOOLS_DIR="$LFS/tools"
mkdir -p "$TOOLS_DIR" || { echo "Erro criando diretório tools"; exit 1; }
chown -R lfs:lfs "$TOOLS_DIR"
echo "Diretório tools criado em $TOOLS_DIR e propriedade atribuída ao usuário lfs."

# -------------------------------
# 6. Preparar diretório de fontes
# -------------------------------
SRC_DIR="$LFS/sources"
mkdir -p "$SRC_DIR" || { echo "Erro criando diretório de fontes"; exit 1; }
chmod a+wt "$SRC_DIR"  # sticky bit
echo "Diretório de fontes preparado: $SRC_DIR"

# -------------------------------
# 7. Baixar lista wget-list
# -------------------------------
echo "Baixando lista wget-list..."
WGET_LIST_URL="http://www.linuxfromscratch.org/lfs/downloads/stable/wget-list"
wget -q "$WGET_LIST_URL" -O "$SRC_DIR/wget-list" || {
    echo "Erro baixando wget-list"
    exit 1
}
echo "Lista wget-list baixada com sucesso."

# -------------------------------
# 8. Baixar pacotes
# -------------------------------
echo "Baixando pacotes LFS..."
wget --input-file="$SRC_DIR/wget-list" --continue --directory-prefix="$SRC_DIR" || {
    echo "Erro baixando pacotes"
    exit 1
}
echo "Pacotes baixados com sucesso."

# -------------------------------
# 9. Baixar e verificar checksums
# -------------------------------
echo "Baixando arquivo de checksums..."
wget -q "http://www.linuxfromscratch.org/lfs/downloads/stable/md5sums" -O "$SRC_DIR/md5sums" || {
    echo "Erro baixando md5sums"
    exit 1
}
cd "$SRC_DIR" || exit 1
echo "Verificando integridade dos pacotes..."
md5sum -c md5sums || {
    echo "Erro na verificação de checksums"
    exit 1
}
echo "Verificação de integridade concluída com sucesso."

# -------------------------------
# 10. Ajustar permissões
# -------------------------------
echo "Ajustando permissões para usuário lfs..."
chown -R lfs:lfs "$LFS"
chmod 1777 "$SRC_DIR"
echo "Permissões configuradas."

# -------------------------------
# 11. Trocar para usuário lfs
# -------------------------------
echo "Mudando para usuário lfs para continuar a construção do LFS..."
echo "Use 'exit' para voltar ao root."
su - lfs
