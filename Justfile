CLOUD_PROVIDER_KIND_VERSION := "0.10.0"
GATEWAY_API_VERSION := "1.4.1"
CILIUM_VERSION := "1.19.0"
CILIUM_CLI_VERSION := `curl -s https://raw.githubusercontent.com/cilium/cilium-cli/main/stable.txt`

_default:
    @just --list --unsorted

up: _install-cloud-provider-kind _create-kind-cluster _install-cilium-cli _install-cilium _cilium-status _install-gateway-api _bg-run-cloud-provider-kind
down: _bg-stop-cloud-provider-kind _delete-kind-cluster

[macos]
_install-cloud-provider-kind:
    @mkdir -p .bin
    @if [ ! -f .bin/cloud-provider-kind ]; then \
        curl -sL https://github.com/kubernetes-sigs/cloud-provider-kind/releases/download/v{{CLOUD_PROVIDER_KIND_VERSION}}/cloud-provider-kind_{{CLOUD_PROVIDER_KIND_VERSION}}_darwin_arm64.tar.gz | tar -xzC .bin cloud-provider-kind; \
        chmod +x .bin/cloud-provider-kind; \
    fi

[linux]
_install-cloud-provider-kind:
    @mkdir -p .bin
    @if [ ! -f .bin/cloud-provider-kind ]; then \
        curl -sL https://github.com/kubernetes-sigs/cloud-provider-kind/releases/download/v{{CLOUD_PROVIDER_KIND_VERSION}}/cloud-provider-kind_{{CLOUD_PROVIDER_KIND_VERSION}}_linux_amd64.tar.gz | tar -xzC .bin cloud-provider-kind; \
        chmod +x .bin/cloud-provider-kind; \
    fi

_create-kind-cluster:
    @if ! kind get clusters | grep -q gateway-api; then \
        kind create cluster --name gateway-api --config config/kind-cluster.yaml; \
    fi

_delete-kind-cluster:
    @if kind get clusters | grep -q gateway-api; then \
        kind delete cluster --name gateway-api; \
    fi

_install-cilium: _helm-repo-add-cilium
    @docker pull quay.io/cilium/cilium:v{{CILIUM_VERSION}}
    @kind load docker-image quay.io/cilium/cilium:v{{CILIUM_VERSION}} --name gateway-api
    @helm install cilium cilium/cilium --version {{CILIUM_VERSION}} \
        --namespace kube-system \
        --set image.pullPolicy=IfNotPresent \
        --set ipam.mode=kubernetes

_install-cilium-cli:
    @mkdir -p .bin
    @if [ ! -f .bin/cilium ]; then \
        curl -sL https://github.com/cilium/cilium-cli/releases/download/{{CILIUM_CLI_VERSION}}/cilium-darwin-arm64.tar.gz | tar xzC .bin; \
        chmod +x .bin/cilium; \
    fi

_helm-repo-add-cilium:
    @helm repo add cilium https://helm.cilium.io/
    @helm repo update

_cilium-status:
    @.bin/cilium status --wait

_install-gateway-api:
    @kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v{{GATEWAY_API_VERSION}}/standard-install.yaml

_bg-run-cloud-provider-kind:
    @mkdir -p .cache
    @if [ -f .cache/cloud-provider-kind.pid ]; then \
        PID=$(cat .cache/cloud-provider-kind.pid); \
        if ps -p "$PID" > /dev/null 2>&1; then \
            echo "cloud-provider-kind is already running (PID $PID)"; \
            exit 0; \
        fi; \
        echo "Stale PID file found, removing..."; \
        rm .cache/cloud-provider-kind.pid; \
    fi; \
    sudo -b sh -c 'nohup .bin/cloud-provider-kind > .cache/cloud-provider-kind.log 2>&1 & echo $! > .cache/cloud-provider-kind.pid'

_bg-stop-cloud-provider-kind:
    @if [ -f .cache/cloud-provider-kind.pid ]; then \
        PID=$(cat .cache/cloud-provider-kind.pid); \
        if ps -p "$PID" > /dev/null 2>&1; then \
            echo "Stopping cloud-provider-kind (PID $PID)..."; \
            sudo kill "$PID"; \
            rm .cache/cloud-provider-kind.pid; \
            echo "Stopped."; \
        else \
            echo "cloud-provider-kind is not running (PID $PID not found). Removing stale PID file."; \
            rm .cache/cloud-provider-kind.pid; \
        fi; \
    else \
        echo "cloud-provider-kind is not running (no PID file)."; \
    fi
