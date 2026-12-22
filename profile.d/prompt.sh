#! /bin/bash

export HISTCONTROL=ignoredups

if [ -f "${KUBECONFIG}" ]; then
  chmod 600 "${KUBECONFIG}"
fi

if [[ $- == *i* && -t 0 && -t 1 && -t 2 && -z ${BLE_VERSION:-} ]]; then
  export USER="${USER:-$(id -un)}"
  # Load ble.sh before prompt setup so Oh My Posh can register its transient prompt.
  source /usr/local/share/blesh/ble.sh --attach=none
fi

if [[ $- == *i* ]]; then
  eval "$(/usr/local/bin/oh-my-posh init bash --config /usr/local/share/devops-cli-azenvs/.ohmy.theme.omp.json)"
fi

source <(kubectl completion bash)
source <(helm completion bash)
source /usr/local/bin/az.completion
source /usr/local/bin/istioctl.bash

alias k=kubectl
complete -F __start_kubectl k

alias ic=istioctl
complete -F __start_istioctl ic

alias tf=terraform

title () {
  local CLUSTER NAMESPACE
  CLUSTER=$(kubectl config view --output 'jsonpath={..current-context}' | sed -r -e 's/([A-Z]+-[A-Z]+).*/\1/')
  if [[ -z $CLUSTER ]]; then
    printf '\e]0;DevOps CLI\a'
    return
  fi
  NAMESPACE=$(kubectl config view --minify --output 'jsonpath={..namespace}')
  echo -ne "\e]0;"
  echo -n "${NAMESPACE} ${CLUSTER} DevOps CLI"
  echo -ne "\a"
}

export -f title
