# taxi

SEO-сайт таксопарка **Космо**: привлечение водителей **Яндекс Такси** на собственном автомобиле.

Стек: Ruby 3.4 · Rails 8 · PostgreSQL · Hotwire/Stimulus · Devise · Pundit · Propshaft.

Таксопарк Космо — сертифицированный партнёр Яндекс Такси. Работа на собственном автомобиле. Гарантированный доход не обещается.

## Быстрый запуск (Docker)

```bash
docker compose up --build
```

- сайт: http://localhost:3000/
- админка: http://localhost:3000/admin/

После старта:

```bash
docker compose exec web bundle exec rails db:migrate
docker compose exec web bundle exec rails taxi:seed_content
```

## Основные URL

- `/` — главная
- `/podklyuchenie/`, `/usloviya-raboty/`, `/rabota-na-svoem-avto/`, `/trebovaniya/`
- `/tarify/`, `/o-kompanii/`, `/dokumenty/`, `/faq/`
- `/goroda/`
- `/go/register` — реферальный redirect (или `self_register_url` в настройках)
- `/sitemap.xml`, `/robots.txt`

## Регистрация водителей (wizard + Яндекс Fleet)

На сайте нет iframe-формы и формы заявки: CTA открывает пошаговый wizard (тип сотрудничества → город, ФИО, телефон и данные водительского удостоверения → создание профиля). Данные ВУ обязательны для Fleet API. После успешного создания показывается инструкция по Яндекс Про и выводу средств.

- Endpoint: `POST /registrations` → `RegistrationsController#create`
- Клиент API: `app/services/fleet_api/client.rb` (`POST /v1/parks/contractors/profile`)
- Журнал: `DriverRegistration` + admin → «Регистрации»
- Понятные ошибки для водителя: `FleetApi::ErrorTranslator`

## Настройки парка (admin → Настройки и ключи)

Контакты:
- `contact_phone`, `contact_telegram`, `contact_max`, `contact_email`
- `self_register_url` — ссылка на форму саморегистрации (legacy)
- `legal_ogrn`, `legal_inn`, `legal_kpp`, `legal_registered_on`, `legal_name`

Яндекс Fleet:
- `fleet_api_key`, `fleet_client_id`, `fleet_park_id` — обязательные ключи
- `fleet_work_rule_id` — обязательный Work Rule ID парка
- `fleet_balance_limit`, `fleet_block_orders_on_balance_below_limit` — параметры account (по умолчанию 0 и true)
- `fleet_default_vat` — НДС для ИП (0, 5, 7, 22), по умолчанию 0
- `fleet_base_url` — по умолчанию `https://fleet-api.taxi.yandex.net`

Без ключей регистрация возвращает водителю понятное сообщение о недоступности, а в админке на дашборде показывается предупреждение.

```bash
docker compose exec web bundle exec rails db:migrate
docker compose exec web bundle exec rails taxi:seed_content
```

## Production (Docker)

```bash
docker compose -f docker-compose.prod.yml up -d --build
```

Нужны переменные: `POSTGRES_PASSWORD`, `RAILS_MASTER_KEY`, `SECRET_KEY_BASE`, `APP_HOST`, `ADMIN_PASSWORD`.

## Репозиторий

https://github.com/trmaxim92/taxi
