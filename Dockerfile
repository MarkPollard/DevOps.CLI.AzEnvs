FROM mcr.microsoft.com/azure-cli:2.94.1-azurelinux3.0

RUN az aks install-cli && \
    tdnf -y install helm && \
    tdnf -y install bash bash-completion && \
    tdnf -y install openssl git curl wget unzip gawk tar vi util-linux procps-ng xz tmux

RUN ble_archive="$(mktemp)" && \
    curl -fsSL https://github.com/akinomyoga/ble.sh/releases/download/nightly/ble-nightly-20261031+1529427.tar.xz -o "$ble_archive" && \
    mkdir -p /usr/local/share/blesh && \
    tar -xJf "$ble_archive" -C /usr/local/share/blesh --strip-components=1 && \
    test -r /usr/local/share/blesh/ble.sh && \
    rm -f "$ble_archive" && \
    curl -LO "https://raw.githubusercontent.com/Azure/azure-cli/dev/az.completion" && \
    mv az.completion /usr/local/bin

RUN istio_dir="$(mktemp -d)" && cd "$istio_dir" && \
    curl -fsSL https://istio.io/downloadIstio -o install.sh && \
    sh install.sh && \
    cp istio-*/bin/istioctl istio-*/tools/istioctl.bash /usr/local/bin/ && \
    cd / && rm -rf "$istio_dir"

RUN TERRAFORM_VERSION="$(curl -sL https://releases.hashicorp.com/terraform | grep -o '/terraform/[0-9]*.[0-9]*.[0-9]*/' | sort -V | tail -1 | awk -F'/' '{ print $3}')" && \
    TERRAFORM_VERSION="${TERRAFORM_VERSION##*/}" && \
    curl -LO "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip" && \
    unzip "terraform_${TERRAFORM_VERSION}_linux_amd64.zip" && rm "terraform_${TERRAFORM_VERSION}_linux_amd64.zip" && \
    mv terraform /usr/local/bin

RUN mkdir k9s-installation && cd ./k9s-installation && \
    K9S_VERSION="$(curl https://api.github.com/repos/derailed/k9s/tags | jq -r '.[0].name')" && \
    curl -LO "https://github.com/derailed/k9s/releases/download/${K9S_VERSION}/k9s_Linux_amd64.tar.gz" && \
    tar xf k9s_Linux_amd64.tar.gz && mv k9s /usr/local/bin && \
    cd ../ && rm -rf k9s-installation

RUN set -eu; \
    temp_dir="$(mktemp -d)"; \
    curl -fsSL https://ohmyposh.dev/install.sh -o "$temp_dir/install-posh.sh"; \
    bash "$temp_dir/install-posh.sh" -d /usr/local/bin; \
    test -x /usr/local/bin/oh-my-posh; \
    rm -rf "$temp_dir"

COPY profile.d/ /etc/profile.d/
COPY --chmod=755 scripts/ /devops-cli-azenvs/bin/
COPY theme/ /usr/local/share/devops-cli-azenvs/
COPY tmux.conf /etc/tmux.conf

# Set UTF-8 for direct commands and for login shells, which reload /etc/locale.conf.
ENV LANG=C.UTF-8
RUN printf 'LANG=%s\n' "$LANG" > /etc/locale.conf

# Bake the custom bin dirs into PATH so `docker exec bash` (non-login shells)
# get the same tools as login shells without re-sourcing profile.d.
ENV PATH="/devops-cli-azenvs/bin:/root/.local/bin:$PATH"

ENTRYPOINT [ "/bin/bash", "--login" ]
