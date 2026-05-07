#!/usr/bin/env bash

XYGENI_HOME="$HOME/.xygeni"
VERSION=1.0.0

XYGENI_FOLDER="xygeni_scanner"
XYGENI_TEMP_DIR="$XYGENI_HOME/tmp"
ZIP_FILE_NAME="xygeni-release.zip"

DOWNLOAD_HOST=https://api.xygeni.io
DOWNLOAD_PATH=/scan/releases
DOWNLOAD_URL=https://get.xygeni.io/latest/scanner/xygeni_scanner.zip
DOCS_URL="https://docs.xygeni.io/"

XYGENI_INSTALL_CHOICE="K"
XYGENI_QUIET=0
XYGENI_VERBOSE=0
XYGENI_INTERACTIVE=0
MIN_JAVA_VERSION=11

function verbose () {
  if [[ $XYGENI_VERBOSE -eq 1 ]]; then
    log "$@"
  fi
}

function log () {
  if [[ $XYGENI_QUIET -eq 0 ]]; then
    echo "$@"
  fi
}


# Helper functions

function parse_args () {
  # Check parameters. Verbosity is disabled by default.
  for i in "$@"; do
    case $i in
      -h|--help)
        XYGENI_VERBOSE=1
        shift
        show_help
        exit 0
        ;;
      -q|--quiet)
        XYGENI_QUIET=1
        shift
        ;;
      -v|--verbose)
        XYGENI_VERBOSE=1
        shift
        ;;
      -V|--version)
        log "Xygeni installation script v$VERSION"
        shift
        exit 0
        ;;
      -i|--interactive)
        XYGENI_INTERACTIVE=1
        shift
        ;;
      -d|--dir)
        XYGENI_HOME="$2"
        shift
        shift
        ;;
      -k|--keep)
        XYGENI_INSTALL_CHOICE="K"
        shift
        ;;
      -o|--overwrite)
        XYGENI_INSTALL_CHOICE="O"
        shift
        ;;
      -u|--username)
        XYGENI_USERNAME="$2"
        shift
        shift
        ;;
      -p|--password)
        XYGENI_PASSWORD="$2"
        shift
        shift
        ;;
      -t|--token)
        XYGENI_TOKEN="$2"
        shift
        shift
        ;;
      -s|--server)
        DOWNLOAD_HOST="$2"
        if [ "$DOWNLOAD_HOST" != "https://api.xygeni.io" ]; then
          DOWNLOAD_URL=$DOWNLOAD_HOST$DOWNLOAD_PATH
        fi
        shift
        shift
        ;;
        -x|--proxy)
        XYGENI_PROXY="$2"
        shift
        shift
        ;;
    esac
  done

  XYGENI_CONFIG_FILE=$XYGENI_HOME/conf/xygeni.yml
  XYGENI_TEMP_DIR="$XYGENI_HOME/tmp"
  ZIP_FILEPATH=$XYGENI_TEMP_DIR/$ZIP_FILE_NAME
}

function show_banner() {
  verbose
  verbose "                                             d8b"
  verbose "                                             Y8P"
  verbose "                                                "
  verbose "888  888 888  888  .d88b.   .d88b.  88888b.  d8b"
  verbose "'Y8bd8P' 888  888 d88P'88b d8P  Y8b 888 '88b 888"
  verbose "  X88K   888  888 888  888 88888888 888  888 888"
  verbose ".d8''8b. Y88b 888 Y88b 888 Y8b.     888  888 888"
  verbose "888  888  'Y88888  'Y88888  'Y8888  888  888 888"
  verbose "              888      888                      "
  verbose "         Y8b d88P Y8b d88P                      "
  verbose "          'Y88P'   'Y88P'                       "
  verbose "                                                "
  verbose "Stop software supply-chain attacks!    xygeni.io"
  verbose
  log     "Running xygeni bash installation script v$VERSION..."
  log     ""
}

function show_help() {
  show_banner

  log -e "\033[1mUsage:\033[0m"
  log "  ./install.sh [-hqvV] [-k|-o] [-u <username> -p <password> | -t <token>] "
  log "               [-s <url>] [-d <directory>]"
  log
  log -e "\033[1mGeneral Options:\033[0m"
  log "  -h, --help                   Print this Help."
  log "  -i, --interactive            Interactive mode."
  log "  -q, --quiet                  Quiet mode."
  log "  -v, --verbose                Verbose mode."
  log "  -V, --version                Print software version."
  log
  log "  -x, --proxy                  Set proxy."
  log
  log -e "\033[1mInstallation Directory Options:\033[0m"
  log "  -d, --dir <directory>        Set installation directory. Default is $XYGENI_HOME."
  log
  log "  -o, --overwrite              Overwrite the existing installation if found. Disabled by default."

  log
  log -e "\033[1mAuthentication options:\033[0m"
  log "  Authentication is mandatory, but credentials can be provided interactively later."
  log
  log "  -t, --token <token>          Set authentication token."
  log
  log "  -p, --password <password>    Set basic authentication password."
  log "  -u, --username <username>    Set basic authentication username."
  log
  log -e "\033[1mServer options:\033[0m"
  log "  -s, --server <url>           Set URL of the server that we want to point to."

  log
  log -e "Please refer to the documentation at $DOCS_URL for advanced usage information."
  log
}

function initial_checks () {
  verbose ">>> Requirements check step"
  # Check if the scanner is already installed

  if [ -d "$XYGENI_HOME" ]; then
    while [[ -z "$XYGENI_INSTALL_CHOICE" || \
      ( "$XYGENI_INSTALL_CHOICE" != "K" && $XYGENI_INSTALL_CHOICE != "O" ) ]]; do
      echo "An existing installation was found at $XYGENI_HOME"
      echo "Please choose an option:"
      echo "  - (K)eep existing installation and exit"
      echo "  - (O)verwrite existing installation"
      read -r XYGENI_INSTALL_CHOICE
    done

    if [[ "$XYGENI_INSTALL_CHOICE" == "K" ]]; then
      echo "Keeping existing installation found at $XYGENI_HOME"
      exit 0
    fi
  fi

  # Check if th environment has all the required dependencies installed
  FAIL=0

  platform=$(uname)

  case ${platform} in
    Darwin*)
      # Special java resolution under MacOS
      if [[ -z "$JAVA_HOME" ]]; then
        if [[ -f "/usr/libexec/java_home" ]]; then
          JAVA_HOME=$(/usr/libexec/java_home)
        else
          JAVA_EXEC="$(which java)"
          JAVA_EXEC="$(readlink "$JAVA_EXEC")"
          JAVA_HOME="$(dirname "$JAVA_EXEC")/java_home"
        fi
      fi
      if [[ -z "$XYGENI_DIR" || ! -d "$XYGENI_DIR" ]]; then
        XYGENI_DIR="$(dirname "$0")"
        XYGENI_DIR=$(cd "$XYGENI_DIR" && pwd -P)
      fi
      ;;
    *)
      if [[ -z "$JAVA_HOME" ]]; then
        JAVA_EXEC="$(which java)"
        JAVA_EXEC="$(readlink -f "$JAVA_EXEC")"
        JAVA_HOME="$(dirname "$JAVA_EXEC")"

        if [[ "$JAVA_HOME" == */bin ]]; then
            JAVA_HOME="$JAVA_HOME/.."
        fi
      fi
      if [[ -z "$XYGENI_DIR" || ! -d "$XYGENI_DIR" ]]; then
        XYGENI_DIR="$(dirname "$0")"
        XYGENI_DIR=$(readlink -f "$XYGENI_DIR")
      fi
      ;;
  esac

  # Try to infer java executable
  if [[ -z "$JAVACMD" ]]; then
    if [[ -n "$JAVA_HOME" ]]; then
      JAVACMD=$JAVA_HOME/bin/java
    else
      JAVACMD=$(which java)
      if [[ -z "$JAVACMD" ]]; then
        JAVACMD=java
      fi
    fi
  fi

  JAVA_VER=$($JAVACMD -version 2>&1)
  if [[ -z $JAVA_VER || $JAVA_VER == *"not found"* ]]; then
    echo "Java executable not found. Xygeni scanner needs JDK $MIN_JAVA_VERSION or higher to run."
    echo "You may download Java from https://jdk.java.net/"
    FAIL=1
  else
    JAVA_VER=$(echo "$JAVA_VER" | grep -v -e JAVA_TOOL_OPTIONS -e _JAVA_OPTIONS -e JDK_JAVA_OPTIONS | head -1 | cut -d'"' -f2 | cut -d'.' -f1 | grep -o '[[:digit:]]\{1,2\}')
    if [[ $JAVA_VER -lt $MIN_JAVA_VERSION ]]; then
      echo "Java $JAVA_VER found. Xygeni scanner needs JDK $MIN_JAVA_VERSION or higher to run."
      echo "You may download Java from https://jdk.java.net/"
      FAIL=1
    fi
  fi

  UNZIP_COMMAND=$(unzip -version 2>&1)
  if [[ -z $UNZIP_COMMAND || $UNZIP_COMMAND == *"not found"* ]]; then
    echo "unzip is mandatory to install the scanner."
    FAIL=1
  fi

  CURL_COMMAND=$(curl 2>&1)
  if [[ -z $CURL_COMMAND || $CURL_COMMAND == *"not found"* ]]; then
    echo "curl is mandatory to install the scanner."
    FAIL=1
  fi

  if [[ $FAIL -eq 1 ]]; then
    echo "Please visit the documentation at $DOCS_URL and check the installation requisites."
    exit 1
  fi
}

function request_user_credentials () {
  verbose
  verbose ">>> Credentials step"

  if [[ -n "$XYGENI_TOKEN" || ( -n "$XYGENI_USERNAME" && -n "$XYGENI_PASSWORD" ) || $XYGENI_INTERACTIVE -eq 0 ]]; then
    return;
  fi

  while [[ -z "$CHOICE" || ( "$CHOICE" != "T" && $CHOICE != "B" ) ]]; do
    echo "Please choose what kind of authentication will you be using:"
    echo "  - (T)oken"
    echo "  - (B)asic Auth (Username and Password)"
    read -r CHOICE
  done

  if [[ "$CHOICE" == "T" ]]; then
    while [ -z "$XYGENI_TOKEN" ]; do
      echo "Enter your user token:"
      read -r -s XYGENI_TOKEN
    done
  else
    while [ -z "$XYGENI_USERNAME" ]; do
      echo "Enter your username:"
      read -r XYGENI_USERNAME
    done

    while [ -z "$XYGENI_PASSWORD" ]; do
      echo "Enter your password:"
      read -r -s XYGENI_PASSWORD
    done
  fi
}

function create_dirs() {
  verbose
  verbose ">>> Create dirs step"

  mkdir -p "$XYGENI_TEMP_DIR"
  chmod 700 "$XYGENI_HOME"
}

function download_scanner () {
  verbose
  verbose ">>> Scanner download step"

  if [[ -n "$XYGENI_TOKEN" ]]; then
    curl -s --show-error --fail -o "$ZIP_FILEPATH" -H "Authorization: Bearer $XYGENI_TOKEN" -L "$DOWNLOAD_URL" ${XYGENI_PROXY:+-x "$XYGENI_PROXY"}
  else
    # shellcheck disable=SC2086
    curl -s --show-error --fail -o "$ZIP_FILEPATH" -u "$XYGENI_USERNAME:$XYGENI_PASSWORD" -L $DOWNLOAD_URL ${XYGENI_PROXY:+-x "$XYGENI_PROXY"}
  fi

  local res=$?
  if test "$res" != "0"; then
    log "The scanner download failed. Curl failed with status code: $res"
    if test "$res" = "22"; then
      log "You're not authorized, please review your credentials."
      log "When Multi-factor authentication is enabled then an API key must be used for authentication."
      exit 126
    fi
    exit 1
  fi
}

function unpack_scanner () {
  verbose
  verbose ">>> Scanner unpacking step"

  chmod u+x "$ZIP_FILEPATH"
  unzip -qqo "$ZIP_FILEPATH" -d "$XYGENI_TEMP_DIR"
  cp -a "$XYGENI_TEMP_DIR/$XYGENI_FOLDER/". "$XYGENI_HOME"

  local res=$?
  if test "$res" != "0"; then
    log "The scanner unpacking failed with status code: $res"
    exit 1
  fi
}

function clean_up() {
  verbose
  verbose ">>> Clean up step"

  rm -rf "$XYGENI_TEMP_DIR"
}

function set_config() {
  verbose
  verbose ">>> Set config step"

  if [[ -n "$XYGENI_TOKEN" ]]; then
    sed -i -e "s/apikey: \${XYGENI_TOKEN}/apikey: '${XYGENI_TOKEN//&/\\&}'/" "$XYGENI_CONFIG_FILE"
  fi

  if [[ -n "$XYGENI_USERNAME" ]]; then
    sed -i -e "s/username: \${XYGENI_USERNAME}/username: '${XYGENI_USERNAME//&/\\&}'/" "$XYGENI_CONFIG_FILE"
  fi

  if [[ -n "$XYGENI_PASSWORD" ]]; then
    sed -i -e "s/password: \${XYGENI_PASSWORD}/password: '${XYGENI_PASSWORD//&/\\&}'/" "$XYGENI_CONFIG_FILE"
  fi

  if [[ -n "$DOWNLOAD_HOST" ]]; then
    sed -i -e "s@url: \${XYGENI_URL:-https://api.xygeni.io}@url: '${DOWNLOAD_HOST}'@" "$XYGENI_CONFIG_FILE"
  fi
}

function encrypt_credentials() {
  verbose
  verbose ">>> Encrypt credentials step"

  _=$($XYGENI_HOME/xygeni util encrypt)
}

function show_quickstart_help () {
  verbose
  log -e "\033[1mCongratulations, installation was successfully completed. Start scanning right now!\033[0m"
  log
  log -e "Run: \033[1m$XYGENI_HOME/xygeni scan -n project_name -d project_path\033[0m"
  log
  log "Please refer to the full documentation at $DOCS_URL for advanced usage information."
  log
}

function show_deprecation() {
  verbose
  log
  log -e "\033[1m⚠️  Scanner install script is deprecated and will be removed in future versions.\033[0m"
  log -e "Please follow \033[1m${DOCS_URL}getting-started/quick-start-with-xygeni-cli\033[0m for installation."
  log
}

# Run
show_deprecation

parse_args "$@"
show_banner
initial_checks
request_user_credentials
create_dirs
download_scanner
unpack_scanner
clean_up
set_config
encrypt_credentials
show_quickstart_help

return 0 2>/dev/null
exit  0
