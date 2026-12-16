#!/bin/bash
export LC_ALL=C
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"

RUNTIME_BASE="${XDG_RUNTIME_DIR:-$HOME/.cache}/wifi_uptime"
mkdir -p "$RUNTIME_BASE" && chmod 700 "$RUNTIME_BASE"

fmt_bytes() {
    awk -v b="$1" 'BEGIN {
        if (b >= 1073741824) printf "%.2f ГБ", b/1073741824;
        else if (b >= 1048576) printf "%.1f МБ", b/1048576;
        else printf "%.0f КБ", b/1024;
    }'
}

fmt_rate() {
    local BITS=$(( $1 * 8 ))
    if [ "$BITS" -ge 1048576 ]; then
        awk -v b="$BITS" 'BEGIN {printf "%.2fМбит/с", b/1048576}'
    else
        awk -v b="$BITS" 'BEGIN {printf (b>=10240 ? "%.0fКбит/с" : "%.1fКбит/с"), b/1024}'
    fi
}

get_uptime() {
    local IFACE="$1"
    local SF="${RUNTIME_BASE}/${IFACE}.state"
    local CF="/sys/class/net/${IFACE}/carrier"
    local OF="/sys/class/net/${IFACE}/operstate"
    local NOW=$(date +%s)
    local CARRIER=0
    [ -r "$CF" ] && CARRIER=$(cat "$CF" 2>/dev/null || echo 0)
    [ "$CARRIER" = "0" ] && [ -r "$OF" ] && {
        local OS=$(cat "$OF" 2>/dev/null)
        [ "$OS" = "up" ] && CARRIER=1
    }
    local PC=0 PS=0
    [ -r "$SF" ] && read PC PS < "$SF" 2>/dev/null
    if [ "$CARRIER" = "1" ]; then
        if [ "$PC" != "1" ] || [ -z "$PS" ] || [ "$PS" = "0" ]; then
            PS=$NOW
        fi
        echo "1 $PS" > "$SF" 2>/dev/null
        local D=$(( NOW - PS ))
        [ "$D" -lt 0 ] && D=0
        local H=$((D / 3600)) M=$(((D % 3600) / 60)) S=$((D % 60))
        if [ "$H" -gt 0 ]; then
            printf "%dч %02dм %02dс" "$H" "$M" "$S"
        else
            printf "%dм %02dс" "$M" "$S"
        fi
    else
        rm -f "$SF" 2>/dev/null
        echo "—"
    fi
}

get_system_uptime() {
    local UP=$(awk '{print int($1)}' /proc/uptime 2>/dev/null)
    [ -z "$UP" ] && { echo "—"; return; }
    local H=$((UP / 3600)) M=$(((UP % 3600) / 60)) S=$((UP % 60))
    if [ "$H" -gt 0 ]; then
        printf "%dч %02dм %02dс" "$H" "$M" "$S"
    else
        printf "%dм %02dс" "$M" "$S"
    fi
}


get_speed() {
    local D="$1" RF="/sys/class/net/${D}/statistics/rx_bytes" TF="/sys/class/net/${D}/statistics/tx_bytes" PF="${RUNTIME_BASE}/${D}.prev" BF="${RUNTIME_BASE}/${D}.base"
    [ ! -r "$RF" ] && echo "0.0Кбит/с|0.0Кбит/с|0 КБ|0 КБ|0 КБ|0 КБ" && return
    local N=$(date +%s%3N) R=$(cat "$RF") T=$(cat "$TF") PT=0 PR=0 PX=0 BR="$R" BT="$T"
    [ -r "$BF" ] && read BR BT < "$BF" || echo "$R $T" > "$BF"
    [ -r "$PF" ] && read PT PR PX < "$PF"
    echo "$N $R $T" > "$PF"
    awk -v n="$N" -v p="$PT" -v r="$R" -v pr="$PR" -v t="$T" -v pt="$PX" -v br="$BR" -v bt="$BT" 'BEGIN{
        dt=(p>0 && n>p)?(n-p)/1000.0:1.0;
        rb=(p>0 && r>=pr)?(r-pr)*8.0/dt:0; tb=(p>0 && t>=pt)?(t-pt)*8.0/dt:0;
        rs=(rb>=1048576)?sprintf("%.2fМбит/с",rb/1048576):sprintf((rb>=10240?"%.0fКбит/с":"%.1fКбит/с"),rb/1024);
        ts=(tb>=1048576)?sprintf("%.2fМбит/с",tb/1048576):sprintf((tb>=10240?"%.0fКбит/с":"%.1fКбит/с"),tb/1024);
        sr=(r>=br)?(r-br):r; st=(t>=bt)?(t-bt):t;
        rt=(sr>=1073741824)?sprintf("%.2f ГБ",sr/1073741824):(sr>=1048576?sprintf("%.1f МБ",sr/1048576):sprintf("%.0f КБ",sr/1024));
        tt=(st>=1073741824)?sprintf("%.2f ГБ",st/1073741824):(st>=1048576?sprintf("%.1f МБ",st/1048576):sprintf("%.0f КБ",st/1024));
        art=(r>=1073741824)?sprintf("%.2f ГБ",r/1073741824):(r>=1048576?sprintf("%.1f МБ",r/1048576):sprintf("%.0f КБ",r/1024)); att=(t>=1073741824)?sprintf("%.2f ГБ",t/1073741824):(t>=1048576?sprintf("%.1f МБ",t/1048576):sprintf("%.0f КБ",t/1024)); printf "%s|%s|%s|%s|%s|%s",rs,ts,rt,tt,art,att;
    }'
}

get_ip() {
    local IFACE="$1" IP=""
    command -v nmcli >/dev/null 2>&1 && pgrep -x NetworkManager >/dev/null 2>&1 && IP=$(nmcli -g IP4.ADDRESS dev show "$IFACE" 2>/dev/null | paste -sd ", " -)
    [ -z "$IP" ] && IP=$(ip -4 -o addr show dev "$IFACE" scope global 2>/dev/null | awk '{print $4}' | paste -sd ", " -)
    echo "$IP"
}

get_iface_label() {
    local D="$1"
    if [ -d "/sys/class/net/${D}/wireless" ] || [[ "$D" == wl* ]]; then echo "WiFi ($D)"
    elif [[ "$D" == usb* ]] || [[ "$D" == enx* ]] || [[ "$D" == enp*u* ]]; then echo "USB ($D)"
    elif [[ "$D" == wg* ]] || [[ "$D" == tun* ]] || [[ "$D" == tap* ]]; then echo "VPN ($D)"
    else echo "Ethernet ($D)"; fi
}

get_details() {
    local D="$1" EXTRA=""
    if [ -d "/sys/class/net/${D}/wireless" ]; then
        local SSID=$(iw dev "$D" link 2>/dev/null | awk -F'SSID: ' '/SSID:/{print $2; exit}')
        local FREQ=$(iw dev "$D" link 2>/dev/null | awk '/freq:/{printf "%.1f ГГц", $2/1000; exit}')
        local SIG=$(awk -v d="${D}:" '$1==d {q=int($3*100/70); if(q>100)q=100; print q"%"}' /proc/net/wireless 2>/dev/null)
        EXTRA=" • Сеть: ${SSID:-Wi-Fi} (${SIG:-?}${FREQ:+, $FREQ})"
    elif [ -r "/sys/class/net/${D}/speed" ]; then
        local SPD=$(cat "/sys/class/net/${D}/speed" 2>/dev/null)
        [ -n "$SPD" ] && [ "$SPD" -gt 0 ] 2>/dev/null && EXTRA=" • Линк: ${SPD} Мбит/с"
    fi
    local GW=$(ip route show default dev "$D" 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="via") g=$(i+1); if($i=="metric") m=$(i+1)} END{if(g) printf " • Шлюз: %s%s", g, (m?" (metric "m")":"")}')
    local MTU=$(cat "/sys/class/net/${D}/mtu" 2>/dev/null)
    echo "${EXTRA}${GW}${MTU:+ • MTU: $MTU}"
}

MODE="plasma"
case "$1" in
    --bar) MODE="bar"; EXTRA_LIST="$2"; SHOW_SPEED="${3:-true}"; AUTO_DETECT="${4:-true}" ;;
    --waybar) MODE="waybar"; EXTRA_LIST="$2"; SHOW_SPEED="${3:-true}"; AUTO_DETECT="${4:-true}" ;;
    *) EXTRA_LIST="$1"; SHOW_SPEED="$2"; AUTO_DETECT="$3" ;;
esac

PRIMARY_DEV=$(ip route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
PRIMARY_ITEM="" OTHER_ITEMS=() TIPS=() WIFI_FOUND=0

add_entry() {
    local DEV="$1" ICON="$2"
    local LABEL=$(get_iface_label "$DEV") UPT=$(get_uptime "$DEV")
    local SPD_RAW=$(get_speed "$DEV")
    local RX=${SPD_RAW%%|*} REST=${SPD_RAW#*|}
    local TX=${REST%%|*} REST2=${REST#*|}
    local RTOT=${REST2%%|*} REST3=${REST2#*|}; local TTOT=${REST3%%|*} REST4=${REST3#*|}; local ARTOT=${REST4%%|*} ATTOT=${REST4#*|}
    local IP=$(get_ip "$DEV") MAC=$(cat "/sys/class/net/${DEV}/address" 2>/dev/null)
    [ "$MAC" = "00:00:00:00:00:00" ] && MAC=""
    local DET=$(get_details "$DEV")
    local R_SHOW="" T_SHOW=""
    [ "$SHOW_SPEED" = "true" ] && { R_SHOW="$RX"; T_SHOW="$TX"; }
    local ENTRY="${ICON};;;${LABEL}: ${UPT};;;${R_SHOW};;;${T_SHOW};;;${IP};;;${MAC}"
    if [ "$DEV" = "$PRIMARY_DEV" ] && [ -z "$PRIMARY_ITEM" ]; then PRIMARY_ITEM="$ENTRY"; else OTHER_ITEMS+=("$ENTRY"); fi
    local SYS_UPT=$(get_system_uptime)
    TIPS+=("<font color="__ACCENT__"><b>${LABEL}</b></font> — время работы: <b>${UPT}</b>${DET}<br>&nbsp;&nbsp;SystemUpTime: <b>${SYS_UPT}</b><br>&nbsp;&nbsp;IPv4-адрес: <b>${IP:-нет}</b> • MAC-адрес: ${MAC:-нет}<br>&nbsp;&nbsp;Скорость: приём <b>${RX}</b> • передача <b>${TX}</b><br>&nbsp;&nbsp;Трафик текущей сессии: принято <b>${RTOT}</b> • отправлено <b>${TTOT}</b><br>&nbsp;&nbsp;Всего с запуска системы: принято <b>${ARTOT}</b> • отправлено <b>${ATTOT}</b>")
}

for DP in /sys/class/net/*; do
    D="${DP##*/}"; [ "$D" = "lo" ] && continue
    T="Ethernet"; [ -d "${DP}/wireless" ] && T="Wi-Fi"; [[ "$D" == usb* ]] && T="USB-модем"
    [[ "$D" == wg* || "$D" == tun* || "$D" == tap* ]] && T="VPN"
    [[ "$D" == virbr* || "$D" == docker* || "$D" == br* || "$D" == veth* ]] && T="Виртуальный"
    echo "${D}|${T}"
done > "${RUNTIME_BASE}/conns.txt"
for DEV_PATH in /sys/class/net/*; do
    DEV="${DEV_PATH##*/}"; [ "$DEV" = "lo" ] && continue
    STATE=$(cat "${DEV_PATH}/operstate" 2>/dev/null); IP_CHK=$(get_ip "$DEV")
    if [ "$STATE" = "down" ] || [ -z "$IP_CHK" ]; then
        rm -f "${RUNTIME_BASE}/${DEV}.up_since" "${RUNTIME_BASE}/${DEV}.prev" "${RUNTIME_BASE}/${DEV}.base"; continue
    fi
    if [ -d "${DEV_PATH}/wireless" ]; then WIFI_FOUND=1; add_entry "$DEV" "network-wireless"
    elif [ "$AUTO_DETECT" = "true" ] || [[ ";${EXTRA_LIST};" == *";${DEV};"* ]]; then add_entry "$DEV" "network-wired"; fi
done

[ "$WIFI_FOUND" -eq 0 ] && OTHER_ITEMS+=("network-offline;;;WiFi: off;;;;;;;;;;;;") && TIPS+=("WiFi: отключен")
ALL=(); [ -n "$PRIMARY_ITEM" ] && ALL+=("$PRIMARY_ITEM"); ALL+=("${OTHER_ITEMS[@]}")
DNS=$(awk '/^nameserver/{printf "%s ", $2}' /etc/resolv.conf 2>/dev/null)
[ -n "$DNS" ] && TIPS+=("<hr>DNS-серверы: <b>${DNS% }</b>")

if [ "$MODE" = "bar" ]; then
    FIRST="${ALL[0]}"; L=$(echo "$FIRST" | awk -F';;;' '{print $2}'); R=$(echo "$FIRST" | awk -F';;;' '{print $3}'); T=$(echo "$FIRST" | awk -F';;;' '{print $4}'); I=$(echo "$FIRST" | awk -F';;;' '{print $5}')
    echo "${L} | ↓${R} ↑${T} | ${I}"; exit 0
elif [ "$MODE" = "waybar" ]; then
    FIRST="${ALL[0]}"; L=$(echo "$FIRST" | awk -F';;;' '{print $2}'); R=$(echo "$FIRST" | awk -F';;;' '{print $3}'); T=$(echo "$FIRST" | awk -F';;;' '{print $4}')
    TIP_ESC=$(printf "%s\\n" "${TIPS[@]}" | sed 's/"/\\"/g' | tr -d '\n')
    printf '{"text": "%s ↓%s ↑%s", "tooltip": "%s"}\n' "$L" "$R" "$T" "$TIP_ESC"; exit 0
fi

OUT_ITEMS=$(printf "%s@@" "${ALL[@]}"); OUT_ITEMS="${OUT_ITEMS%@@}"
OUT_TIP=$(printf "%s<br>" "${TIPS[@]}")
printf "%s|%s<br><i>Двойной клик левой кнопкой мыши — скопировать IPv4 с маской • Нажатие на колёсико мыши — скопировать MAC-адрес</i>" "$OUT_ITEMS" "$OUT_TIP"
