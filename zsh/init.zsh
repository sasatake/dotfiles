# ===== options (home-manager の programs.zsh で未カバー分) =====
setopt correct
setopt list_packed
setopt auto_cd
setopt hist_reduce_blanks
setopt hist_no_store

# ===== cargo =====
[ -f "$HOME/.cargo/env" ] && source "$HOME/.cargo/env"

# ===== history を fzf で検索 (^r) =====
function select-history() {
  BUFFER=$(history -n -r 1 | fzf --no-sort +m --query "$LBUFFER" --prompt="History > ")
  CURSOR=$#BUFFER
}
zle -N select-history
bindkey '^r' select-history

# ===== custom functions =====
count() {
    word=$1
    echo ${#word}
}

abort(){
    echo "$@" 1>&2
}

aroles() {
    type aws > /dev/null 2>&1 || abort "aws-cli is required"
    type jq  > /dev/null 2>&1 || abort "jq is required"
    type fzf > /dev/null 2>&1 || abort "fzf is required"

    role=`aws iam list-roles | jq -r ".Roles[].RoleName" | fzf`
    echo 'selected role is '${role}
    attached_role_policies=`aws iam list-attached-role-policies --role-name ${role}`
    policy=`echo ${attached_role_policies} | jq -r ".AttachedPolicies[].PolicyName" | fzf`
    echo 'selected policy is '${policy}
    policy_arn=`echo ${attached_role_policies} | jq -r '.AttachedPolicies[] | select(.PolicyName == "'${policy}'") | .PolicyArn'`
    policy_version=`aws iam get-policy --policy-arn ${policy_arn} | jq -r '.Policy.DefaultVersionId'`
    aws iam get-policy-version --policy-arn ${policy_arn} --version-id ${policy_version}
}

s3_cp(){
    echo $1
    [ -z "$1" ] && abort "file not specified" && return
    bucket=`aws s3 ls | awk '{ print $3 }' | fzf`
    suffix=`aws s3 ls $bucket --recursive \
        | sed 's#/[^/]*$##g' \
        | awk '!colname[$4]++{print $4}' \
        | sed "s#^#${bucket}/#g" \
        | fzf`
    aws s3 cp $1 s3://$suffix/
}

cloudfront_clear_cache(){
    distributions=`aws cloudfront list-distributions`
    alias=`echo ${distributions} | jq -r '.DistributionList.Items[].Aliases.Items[0]' | fzf`
    distribution_id=`echo ${distributions} | jq -r '.DistributionList.Items[] | select(.Aliases.Items[0] == "'${alias}'") | .Id'`
    aws cloudfront create-invalidation --distribution-id ${distribution_id} --paths '/*'
    echo "distribution-id: "${distribution_id}", alias: "${alias}" is created invalidation"
}

az-account-switch(){
    accounts=`az account list`
    selectedAccount=`echo ${accounts} | jq -r '.[].name' | fzf`
    selectedAccountId=`echo ${accounts} | jq -r '.[] | select(.name == "'${selectedAccount}'") | .id'`
    az account set --subscription $selectedAccountId
    echo "switch account ${selectedAccount}"
}

repo-create(){
    [ -v $1 ] && abort "repo name is required" && return
    echo "create ${1}"
    ghq create sasatake/${1}
    cd $(ghq root)/github.com/sasatake/${1}
    gh repo create ${1} --public
    code ./
}

# ===== brew install/uninstall を dotfiles の Brewfile に自動同期 =====
_brew_file_rel=brew/Brewfile

brew_file_is_modified(){
    [ -n "$(git -C $DOTFILES_REPO status --porcelain -- $_brew_file_rel)" ]
}

sync_brew_file(){
  local _result=$1 _message=$2

  [ $_result -eq 0 ] || return

  git -C $DOTFILES_REPO pull --rebase --autostash
  brew bundle dump --file=$BREW_FILE --force
  if brew_file_is_modified; then
    git -C $DOTFILES_REPO add $_brew_file_rel
    git -C $DOTFILES_REPO commit -m "$_message"
    git -C $DOTFILES_REPO push
  fi
}

precmd_hook() {

    _precmd_result=$?
    _precmd=(`history | tail -1 | xargs | cut -d ' ' -f 2-`)

    case $_precmd[@] in
      "brew install"* | "brew cask install"* )
        sync_brew_file $_precmd_result "add $_precmd[${#_precmd[@]}]" ;;
      "brew uninstall"* | "brew cask uninstall"* )
        sync_brew_file $_precmd_result "remove $_precmd[${#_precmd[@]}]" ;;
      * ) : ;;
    esac

}

autoload -Uz add-zsh-hook
add-zsh-hook precmd precmd_hook
