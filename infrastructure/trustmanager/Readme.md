# trust-manager

Раздаёт набор доверенных CA-сертификатов (trust bundle) во все namespace кластера в виде ConfigMap, чтобы поды доверяли внутренним сертификатам.

trust-manager не привязан к конкретному CA: в bundle можно собирать любые источники (корни внутренних CA, публичные CA, корпоративные сертификаты). В текущей конфигурации источник один, корень step-ca, и он приведён как пример. Другие CA добавляются теми же способами (см. «Добавление других источников»).

Управляется через ArgoCD (GitOps), ручной `helm install` не нужен.

## Структура

```
trustmanager/
├── manifests/
│   └── ca-bundle.yaml                       # ресурс Bundle
├── trustmanager-application.yaml            # ArgoCD Application: Helm-чарт trust-manager
└── trustmanager-manifest-application.yaml   # ArgoCD Application: манифесты из manifests/
```

| Файл | Что делает | Sync-wave |
|---|---|---|
| `trustmanager-application.yaml` | ставит чарт `trust-manager` (CRD, контроллер) в namespace `cert-manager` | 5 |
| `trustmanager-manifest-application.yaml` | применяет `manifests/` (ресурс `Bundle`) | 7 |

Манифесты идут после чарта, потому что `Bundle` нельзя создать, пока не появились CRD trust-manager. Для этого же стоит `SkipDryRunOnMissingResource=true`.

## Как это работает

```
ConfigMap step-ca-root          Bundle trust-ca             ConfigMap trust-ca
(namespace cert-manager)  --->  (cluster-scoped)  --->      (в каждом namespace)
ключ: root_ca.crt                                           ключ: trust-bundle.pem
```

1. Источник (в текущей конфигурации это корень step-ca): ConfigMap `step-ca-root` с ключом `root_ca.crt`. Он должен лежать в trust namespace trust-manager (по умолчанию `cert-manager`). Из других namespace источники не читаются.
2. `Bundle` с именем `trust-ca` собирает источники в один PEM-файл.
3. trust-manager создаёт в каждом namespace ConfigMap с тем же именем, что у `Bundle` (`trust-ca`), ключ `trust-bundle.pem`.

В `Bundle` сейчас только корень step-ca. Системные CA (`useDefaultCAs`) не добавлены.

## Добавление других источников

В `spec.sources` можно перечислить несколько источников, trust-manager склеит их в один файл:

```yaml
spec:
  sources:
  - useDefaultCAs: true            # публичные CA (в чарте должен быть включён default CA package)
  - configMap:                     # корень step-ca (текущий источник)
      name: step-ca-root
      key: root_ca.crt
  - configMap:                     # любой другой внутренний CA
      name: other-ca-root
      key: ca.crt
  - inLine: |                      # или сертификат прямо в манифесте
      -----BEGIN CERTIFICATE-----
      ...
      -----END CERTIFICATE-----
```

Источники типа `configMap` и `secret` должны лежать в trust namespace trust-manager (по умолчанию `cert-manager`). Корни CA публичные, поэтому `inLine` или ConfigMap в git безопасны.

## Первичная настройка (для источника step-ca)

Корень CA публичный, его можно хранить в git. Но ConfigMap-источник сейчас в манифестах не описан, поэтому создай его один раз:

```bash
# корень берётся на хосте step-ca или любой машине со step CLI
step ca root root_ca.crt

kubectl create configmap step-ca-root -n cert-manager \
  --from-file=root_ca.crt=root_ca.crt
```

Проверь отпечаток, он должен совпадать с отпечатком CA:

```bash
openssl x509 -in root_ca.crt -noout -subject -fingerprint -sha256
```

Чтобы ConfigMap восстанавливался вместе с кластером, можно добавить его в `manifests/` отдельным файлом:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: step-ca-root
  namespace: cert-manager
data:
  root_ca.crt: |
    -----BEGIN CERTIFICATE-----
    ...
    -----END CERTIFICATE-----
```

## Проверка

```bash
# Bundle применён и синхронизирован
kubectl get bundle trust-ca
kubectl describe bundle trust-ca

# ConfigMap появился в нужном namespace
kubectl get configmap trust-ca -n argocd

# сколько сертификатов в bundle
kubectl get configmap trust-ca -n argocd \
  -o jsonpath='{.data.trust-bundle\.pem}' | grep -c BEGIN
```

У `Bundle` должен быть `Synced: True`. Если нет, смотри `describe`: частые причины это отсутствующий ConfigMap `step-ca-root` или неверное имя ключа.

## Как подключить в поды

Пример из values ArgoCD (repo-server):

```yaml
repoServer:
  volumes:
  - name: trust-ca
    configMap:
      name: trust-ca
  volumeMounts:
  - mountPath: /etc/ssl/certs/ca.pem
    name: trust-ca
    subPath: trust-bundle.pem
    readOnly: true
```

Поды читают файл только при старте. После обновления bundle перезапусти потребителей:

```bash
kubectl rollout restart -n argocd deploy/argocd-repo-server
```

## Смена или добавление корня

1. Обнови ConfigMap источника (например, `step-ca-root`) или добавь новый источник в `Bundle`, например при ротации корня.
2. trust-manager обновит `trust-ca` во всех namespace сам.
3. Перезапусти потребителей, которые монтируют bundle.

Старый корень убирай только после того, как всё, что на нём держалось, переведено на новый.

## Что здесь не относится к trust-manager

- Поле `caBundle` в `ClusterIssuer` (cert-manager -> ACME-сервер, например step-ca) заполняется отдельно: это inline-поле, trust-manager его не трогает.
- Клиенты вне кластера (браузер, `curl`, `argocd` CLI) получают корень step-ca обычной установкой в системное хранилище доверия.