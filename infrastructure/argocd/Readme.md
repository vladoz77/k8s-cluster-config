# ArgoCD

ArgoCD, который управляет сам собой через GitOps: чарт `argo-cd` ставится ArgoCD-приложением, values лежат в этом репозитории. Ручной `helm install` / `helm upgrade` не нужен (и конфликтует с ArgoCD, см. «Эксплуатация»).

## Структура

```
argocd/
├── argocd-application.yaml   # Application: чарт argo-cd и values из git
├── values.yaml               # конфигурация чарта и дополнительные Kubernetes-ресурсы
└── Readme.md                 # документация компонента
```

## Как устроено

`argocd-application.yaml` использует два источника:

1. этот репозиторий с `ref: myRepo`, откуда берётся values-файл;
2. Helm-репозиторий `argo-helm`, чарт `argo-cd` (версия зафиксирована в `targetRevision`).

Values подключаются через `$myRepo/infrastructure/argocd/values.yaml`. Sync-wave `8`: приложение синхронизируется после trust-manager (волны 5 и 7), потому что repo-server монтирует ConfigMap `trust-ca`.

Текущая конфигурация:

| Параметр | Значение |
|---|---|
| Helm-чарт | `argo-cd` |
| Версия чарта | `10.20.0` |
| Версия образа ArgoCD | `v3.6.3` |
| Redis | `redis:8.2.3-alpine` |
| Реплики контроллера | `1` |
| Resource tracking | `annotation` |

## Зависимости

Для работы нужно, чтобы существовали:

| Что | Зачем |
|---|---|
| Gateway API CRD, Envoy Gateway, `Gateway` `envoy-gateway` в `envoy-gateway-system` | HTTPRoute для доступа к UI |
| Listener `https` с hostname `*.app.int.devhomelab.site` и сертификатом `wildcard-app-tls` | TLS для внутреннего домена |
| Listener `http` на порту `80` | HTTP-доступ к `argocd.devhomelab.site` |
| Запись `*.app` (A) в зоне `int.devhomelab.site` на IP Gateway (`192.168.2.150`) | резолв имени |
| ConfigMap `trust-ca` в namespace `argocd` (создаёт trust-manager) | доверие к внутреннему CA у repo-server |

## Доступ

Основной внутренний адрес с TLS:

- UI: `https://argocd.app.int.devhomelab.site`
- Дополнительный адрес: `http://argocd.devhomelab.site`
- Дополнительные URL регистрируются в `configs.cm.additionalUrls`.

- TLS терминирует Gateway (wildcard-сертификат от step-ca через cert-manager).
- `argocd-server` запущен с `--insecure`, то есть отвечает по HTTP на порту 80, и Envoy ходит к нему без TLS. Это внутренний трафик кластера. Иначе Envoy упёрся бы в самоподписанный сертификат сервера и вернул 503.
- Основной внутренний `HTTPRoute` собирает чарт из `server.httproute`:
  - `sectionName` равен имени listener'а (`https`);
  - каждый hostname попадает под wildcard listener'а (`*.app.int.devhomelab.site`), иначе route не будет принят;
  - `global.domain` совпадает с hostname, от него строится `configs.cm.url` (ссылки, SSO).
  - Listener сейчас принимает route из любых namespace (`allowedRoutes.from: All`), поэтому лейбл на namespace `argocd` не нужен. Если позже ограничишь listener через `from: Selector`, добавь на namespace соответствующий лейбл.
- Дополнительный route `argocd-public` создаётся в `extraObjects`:
  - принимает имя `argocd.devhomelab.site`;
  - привязан к listener `http`;
  - не использует TLS;
  - направляет трафик на сервис `argocd-server:80`.

Для production-доступа предпочтителен HTTPS-адрес с TLS. Дополнительный HTTP-адрес не должен публиковаться наружу без внешней TLS-терминации.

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

После смены хэша обнови `values.yaml`, запуши изменение в git и дождись синхронизации приложения.

## Доверие к внутреннему CA (repo-server)

Repo-server монтирует `trust-ca` как `/etc/ssl/certs/ca.pem`, чтобы ходить по HTTPS в сервисы с сертификатами внутреннего CA (GitLab, Helm-реестры). Файл читается только при старте пода. После обновления bundle:

```bash
kubectl rollout restart -n argocd deploy/argocd-repo-server
```

Подробности о раздаче bundle: [`../trustmanager/Readme.md`](../trustmanager/Readme.md).

## Метрики

Prometheus-аннотации выставлены на сервисах компонентов:

| Компонент | Порт |
|---|---|
| application-controller | 8082 |
| server | 8083 |
| repo-server | 8084 |
| applicationset-controller | 8080 |
| notifications | 9001 |

## Проверка

```bash
# Статус самого Application
kubectl get application argocd -n argocd
kubectl describe application argocd -n argocd

# Подходит ли конфигурация без ручного Helm-релиза
kubectl get pods -n argocd
kubectl get httproute -n argocd

# Доступность routes и listener'ов
kubectl get gateway -n envoy-gateway-system envoy-gateway
kubectl describe httproute argocd-public -n argocd
```

Основной `HTTPRoute` может иметь имя вида `argocd-server`, а дополнительный маршрут называется `argocd-public`. В описании routes проверяй:

- `Accepted=True`;
- `ResolvedRefs=True`;
- hostname соответствует одному из listener'ов;
- backend-ссылка ведёт на `argocd-server` с портом `80`.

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

