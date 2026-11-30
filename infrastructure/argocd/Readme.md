# ArgoCD

ArgoCD, который управляет сам собой через GitOps: чарт `argo-cd` ставится ArgoCD-приложением, values лежат в этом репозитории. Ручной `helm install` / `helm upgrade` не нужен (и конфликтует с ArgoCD, см. «Эксплуатация»).

## Структура

```
argocd/
├── argocd-application.yaml   # Application: чарт argo-cd + values из git
└── values.yaml               # values чарта
```

## Как устроено

`argocd-application.yaml` использует два источника:

1. этот репозиторий с `ref: myRepo`, откуда берётся values-файл;
2. Helm-репозиторий `argo-helm`, чарт `argo-cd` (версия зафиксирована в `targetRevision`).

Values подключаются через `$myRepo/infrastructure/argocd/values.yaml`. Sync-wave `8`: приложение синхронизируется после trust-manager (волны 5 и 7), потому что repo-server монтирует ConfigMap `trust-ca`.

## Зависимости

Для работы нужно, чтобы существовали:

| Что | Зачем |
|---|---|
| Gateway API CRD, Envoy Gateway, `Gateway` `envoy-gateway` в `envoy-gateway-system` | `HTTPRoute` для доступа к UI |
| Listener `https` с hostname `*.app.int.devhomelab.site` и сертификатом `wildcard-app-tls` | TLS на Gateway |
| Запись `*.app` (A) в зоне `int.devhomelab.site` на IP Gateway (`192.168.2.150`) | резолв имени |
| ConfigMap `trust-ca` в namespace `argocd` (создаёт trust-manager) | доверие к внутреннему CA у repo-server |

## Доступ

UI: `https://argocd.app.int.devhomelab.site`

- TLS терминирует Gateway (wildcard-сертификат от step-ca через cert-manager).
- `argocd-server` запущен с `--insecure`, то есть отвечает по HTTP на порту 80, и Envoy ходит к нему без TLS. Это внутренний трафик кластера. Иначе Envoy упёрся бы в самоподписанный сертификат сервера и вернул 503.
- Требования к `HTTPRoute` (чарт собирает его из `server.httproute`):
  - `sectionName` равен имени listener'а (`https`);
  - каждый hostname попадает под wildcard listener'а (`*.app.int.devhomelab.site`), иначе route не будет принят;
  - `global.domain` совпадает с hostname, от него строится `configs.cm.url` (ссылки, SSO).
  - Listener сейчас принимает route из любых namespace (`allowedRoutes.from: All`), поэтому лейбл на namespace `argocd` не нужен. Если позже ограничишь listener через `from: Selector`, добавь на namespace соответствующий лейбл.

CLI:

```bash
argocd login argocd.app.int.devhomelab.site --grpc-web
```

`--grpc-web` нужен, потому что gRPC надёжнее ходит через HTTP-прокси в обёртке gRPC-web.

### Запасной доступ

Если Gateway, DNS или сертификат недоступны (в том числе когда чинится сам ArgoCD):

```bash
kubectl port-forward -n argocd svc/argocd-server 8080:80
# UI: http://localhost:8080
```

## Пароль admin

В values хранится только bcrypt-хэш (`configs.secret.argocdServerAdminPassword`), не пароль. Хэш всё равно можно подбирать офлайн, поэтому если репозиторий публичный, лучше вынести его из git (SOPS, Sealed Secrets) или отключить локального admin после настройки SSO.

Сгенерировать хэш:

```bash
argocd account bcrypt --password '<пароль>'
```

Не коммить пароль открытым текстом и не вставляй его в чаты и тикеты.

## Доверие к внутреннему CA (repo-server)

Repo-server монтирует `trust-ca` как `/etc/ssl/certs/ca.pem`, чтобы ходить по HTTPS в сервисы с сертификатами внутреннего CA (GitLab, Helm-реестры). Файл читается только при старте пода. После обновления bundle:

```bash
kubectl rollout restart -n argocd deploy/argocd-repo-server
```

Подробности о раздаче bundle: `../trustmanager/README.md`.

## Метрики

Prometheus-аннотации выставлены на сервисах компонентов:

| Компонент | Порт |
|---|---|
| application-controller | 8082 |
| server | 8083 |
| repo-server | 8084 |
| applicationset-controller | 8080 |
| notifications | 9001 |

## Эксплуатация

**Обновление чарта или values:**

1. Измени `targetRevision` в `argocd-application.yaml` или `values.yaml`.
2. Запушь в git.
3. Дождись синка или запусти его:
   ```bash
   kubectl annotate application -n argocd argocd argocd.argoproj.io/refresh=hard --overwrite
   ```

При синке `argocd-server` перезапускается, и UI пропадает примерно на минуту. Это нормально, так как ArgoCD обновляет сам себя.

**Не запускай `helm upgrade` вручную.** ArgoCD рендерит чарт через `helm template` и не создаёт helm-релиз. Ручной апгрейд падает с ошибкой `invalid ownership metadata`.

**Восстановление, если ArgoCD недоступен:**

```bash
kubectl apply -n argocd -f infrastructure/argocd/argocd-application.yaml
```

Если сам ArgoCD удалён, его надо ставить заново (bootstrap), а после этого он подхватит остальные приложения из git.

