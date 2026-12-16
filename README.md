# NetworkUpTimeMonitor (Активные сетевые подключения)

Лёгкий и полностью автономный монитор активных сетевых подключений для **KDE Plasma 5**, **KDE Plasma 6**, а также **XFCE, GNOME, Waybar и Polybar**. Считывает состояние интерфейсов, скорость и счётчики трафика напрямую из ядра Linux (`/sys/class/net/`, `/proc/net/`, `/proc/uptime`, `iproute2`) без сторонних зависимостей и без `NetworkManager`.

## Основные возможности (RU)
* **Точный учёт времени соединения (Carrier Tracking):** отслеживает физическое состояние несущей (`carrier` / `operstate`) напрямую в ядре Linux — таймер не сбрасывается при продлении DHCP-аренды.
* **Скорость и двойной счётчик трафика:** измерение скорости приёма и передачи с миллисекундной точностью (`Кбит/с` / `Мбит/с`), раздельный учёт трафика **текущей сессии** и **с момента запуска системы**, а также общий аптайм ОС (`SystemUpTime`).
* **Интерактивная карточка-подсказка:** прокручиваемое окно с выделением названий интерфейсов акцентным цветом темы, отображением шлюза, DNS-серверов, частоты и сигнала Wi-Fi, скорости порта Ethernet и MTU.
* **Быстрое копирование:** двойной клик левой кнопкой мыши копирует IPv4-адрес с маской (`192.168.8.200/24`), нажатие на колёсико мыши копирует MAC-адрес.
* **Адаптивный интерфейс (по умолчанию 500 px):** настраиваемая прозрачность фона, размер шрифта, цветовая роль и ручной выбор физических или виртуальных интерфейсов (`Ethernet`, `WiFi`, `USB`, `VPN`, `virbr*`, `docker*`).

## Установка (RU)
* **KDE Plasma 5:** `kpackagetool5 -t Plasma/Applet -i releases/NetworkUpTimeMonitor-1.0-plasma5.plasmoid`
* **KDE Plasma 6:** `kpackagetool6 -t Plasma/Applet -i releases/NetworkUpTimeMonitor-1.0-plasma6.plasmoid`
* **XFCE (`genmon`) / GNOME (`Executor`) / Polybar:** `/path/to/wifi_uptime.sh --bar`
* **Waybar (JSON):** `/path/to/wifi_uptime.sh --waybar`

---

# NetworkUpTimeMonitor (Active Network Connections)

A lightweight, completely self-contained network connection monitor for **KDE Plasma 5**, **KDE Plasma 6**, as well as **XFCE, GNOME, Waybar, and Polybar**. Reads interface states, speeds, and traffic counters directly from Linux kernel interfaces (`/sys/class/net/`, `/proc/net/`, `/proc/uptime`, `iproute2`) with zero external dependencies and without requiring `NetworkManager`.

## Key Features (EN)
* **Hardware Carrier-Tracking Uptime:** tracks physical link carrier state (`carrier` / `operstate`) directly in the Linux kernel — connection timers never reset during DHCP lease renewals.
* **Speed & Dual Traffic Counters:** millisecond-precision RX/TX rates (`Кбит/с` / `Мбит/с`), separate counters for **current session traffic** and **total traffic since system boot**, plus overall `SystemUpTime`.
* **Interactive Scrollable Tooltip:** rich-text popup with theme accent-colored interface headers, default gateway, DNS servers, Wi-Fi frequency/signal strength, Ethernet link speed, and MTU.
* **Quick Clipboard Actions:** double-clicking an interface row copies its IPv4 address with CIDR mask (`192.168.8.200/24`); middle-clicking copies the MAC address.
* **Adaptive Layout (500 px default width):** customizable background opacity, font size, theme color role, and manual selection of physical or virtual interfaces (`Ethernet`, `WiFi`, `USB`, `VPN`, `virbr*`, `docker*`).

## Installation (EN)
* **KDE Plasma 5:** `kpackagetool5 -t Plasma/Applet -i releases/NetworkUpTimeMonitor-1.0-plasma5.plasmoid`
* **KDE Plasma 6:** `kpackagetool6 -t Plasma/Applet -i releases/NetworkUpTimeMonitor-1.0-plasma6.plasmoid`
* **XFCE (`genmon`) / GNOME (`Executor`) / Polybar:** `/path/to/wifi_uptime.sh --bar`
* **Waybar (JSON):** `/path/to/wifi_uptime.sh --waybar`

## Links & License
* **OpenDesktop / KDE Store:** [NetworkUpTimeMonitor on OpenDesktop](https://opendesktop.org "NetworkUpTimeMonitor on OpenDesktop")
* **Author:** KoX (`frame.kox@gmail.com`) | **Version:** 1.0.0 | **License:** GPL-3.0
