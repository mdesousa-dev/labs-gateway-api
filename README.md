# Gateway API Lab

Ce projet fournit un environnement local complet pour expérimenter avec l'[API Gateway de Kubernetes](https://gateway-api.sigs.k8s.io/), en utilisant :
- **[Kind](https://kind.sigs.k8s.io/)** : Pour exécuter un cluster Kubernetes localement dans Docker.
- **[Cilium](https://cilium.io/)** : Comme CNI (Container Network Interface) et implémentation de Gateway API.
- **[Cloud Provider Kind](https://github.com/kubernetes-sigs/cloud-provider-kind)** : Pour exposer les services de type LoadBalancer et interagir avec le réseau de l'hôte.

## Prérequis

Ce projet utilise [asdf](https://asdf-vm.com/) pour gérer les versions des outils nécessaires (comme `just`, `kind`, `kubectl` et `helm`).

Les seuls prérequis à installer sur votre machine sont :
- [Docker](https://www.docker.com/) (le daemon doit être lancé)
- [asdf](https://asdf-vm.com/)
- `curl` et `tar` (généralement préinstallés)

Une fois ces outils présents, installez les dépendances du projet via :

```bash
while read -r plugin _; do \
    asdf plugin add $plugin > /dev/null 2>&1 || true; \
    asdf plugin update $plugin > /dev/null 2>&1 || true; \
    if asdf install $plugin > /dev/null 2>&1; then \
        echo "$plugin installed"; \
    else \
        echo "Error installing $plugin" >&2; \
    fi; \
done < .tool-versions
```

## Installation et Démarrage

Le projet utilise un `Justfile` pour automatiser l'installation des binaires nécessaires et la configuration du cluster.

Pour lancer l'environnement complet, exécutez simplement :

```bash
just up
```

Cette commande effectue les actions suivantes :
1. Télécharge les binaires `cloud-provider-kind` et `cilium-cli` dans le dossier local `.bin/`.
2. Crée un cluster Kind nommé `gateway-api` avec une configuration spécifique (CNI par défaut désactivé pour laisser place à Cilium).
3. Installe **Cilium** sur le cluster.
4. Installe les **CRDs Gateway API** officiels.
5. Lance `cloud-provider-kind` en arrière-plan (⚠️ **nécessite les privilèges sudo** pour configurer les routes réseau).

> **Note :** Le binaire `cloud-provider-kind` tournera en arrière-plan et ses logs seront disponibles dans `.cache/cloud-provider-kind.log`.

## Utilisation

Une fois le cluster opérationnel (vérifié par `just up`), vous pouvez déployer des exemples.

### Déployer l'exemple "Simple Gateway"

Le dossier `manifests/simple-gw` contient une configuration basique avec une Gateway, une HTTPRoute et une application de test.

```bash
kubectl apply -f manifests/simple-gw/manifest.yaml
```

Vérifiez que la Gateway a bien reçu une adresse IP (fournie par `cloud-provider-kind`) :

```bash
kubectl get gateway
```

Si tout fonctionne, vous devriez voir une adresse IP externe (ADDRESS) assignée à votre Gateway `prod-web`.

Pour tester le service, vous pouvez utiliser curl :

```bash
curl <GATEWAY-IP>/hostname
```

## Nettoyage

Pour supprimer le cluster et arrêter proprement le processus `cloud-provider-kind` en arrière-plan :

```bash
just down
```

## Structure du Projet

- **`Justfile`** : Définit les commandes d'automatisation (`up`, `down`, etc.).
- **`config/`** : Contient la configuration du cluster Kind (`kind-cluster.yaml`).
- **`manifests/`** : Contient les manifestes Kubernetes pour les démos et tests.
- **`.bin/`** : Dossier créé automatiquement pour stocker les outils CLI téléchargés localement.
- **`.cache/`** : Dossier créé automatiquement pour les logs et fichiers PID.
