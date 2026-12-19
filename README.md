# Campus Delivery & Store Ecosystem

Полноценная экосистема доставки внутри кампуса, включающая два мобильных приложения на **Flutter** (для студентов-покупателей и для курьеров) и легкий **Python** бэкенд для синхронизации заказов в реальном времени.

---

## 📱 Скриншоты приложений

| Приложение курьера | Campus Store (Светлая тема) | Campus Store (Темная тема) |
| :---: | :---: | :---: |
| 
<img width="253" height="477" alt="image" src="https://github.com/user-attachments/assets/d67227ee-db7b-446d-ad9f-7d3d6370d212" /> | <img width="252" height="490" alt="image" src="https://github.com/user-attachments/assets/0a4f5cd2-8f1e-4b18-a499-4b00b230eacb" /> | <img width="221" height="419" alt="image" src="https://github.com/user-attachments/assets/ce413c68-1223-49e6-ba5f-824c64d00c33" /> |

---

## 🧩 Архитектура проекта

* **`campus_store/`** — клиентское приложение для студентов (каталог товаров, контроль семестрового бюджета `Semester Budget`, корзина, диплинки, светлая и темная темы).
* **`campus_courier/`** — приложение для курьеров кампуса (выход на линию, демо-карта маршрута, прием заказов из Campus Store, учет заработка в `₸` и история доставок).
* **`campus_server/`** — легкий HTTP-сервер на Python (`server.py`) и база данных SQLite (`orders.db`).

---

## 

### 1. Курьерка 
<img width="253" height="477" alt="image" src="https://github.com/user-attachments/assets/d67227ee-db7b-446d-ad9f-7d3d6370d212" />

```bash
cd campus_server/server
python server.py
```

### 2. Кампуска 
<img width="252" height="490" alt="image" src="https://github.com/user-attachments/assets/0a4f5cd2-8f1e-4b18-a499-4b00b230eacb" />

```bash
cd campus_store
flutter pub get
flutter run
```

### 3. Темная тема и сохранение краш тесты бро
<img width="221" height="419" alt="image" src="https://github.com/user-attachments/assets/ce413c68-1223-49e6-ba5f-824c64d00c33" />

```bash
cd campus_courier
flutter pub get
flutter run
```
