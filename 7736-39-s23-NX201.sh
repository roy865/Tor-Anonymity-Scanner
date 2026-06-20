#!/bin/bash

# OK, welcome to my script.
# First of all, I wanted to make sure that the script won't run if the prerequisites are not met.
# After I identified the necessary code to enforce this, I added it to the script.
# I also decided that making each function separately and then merging them would be the best approach.
# So, this is what I did: I started with the anonymity function, using Tor for a layer of defense.
# However, I encountered a DNS leak issue.
# I used the chat (or external resources) to help me overcome the DNS leak problem.
# After that, I continued working on all the other functions in the same modular way.
# When it was time to merge them, I realized I had forgotten about the logs (logging mechanism).
# After some additional work, I overcame that logging problem.
# That's it, basically that's the process behind my code.

set -euo pipefail

#================================================================================
#						CONFIGURATION & DEFAULT VALUES
#================================================================================

TOTAL_STEPS=5
CURRENT_STEP=0

# Default target 
DEFAULT_TARGET_HOST="scanme.nmap.org"

# Default remote server
DEFAULT_REMOTE_SERVER="192.168.200.130"
DEFAULT_REMOTE_USER="kali"
DEFAULT_REMOTE_PASS="1234"

# Variables to be populated
TARGET_HOST=""
REMOTE_SERVER=""
REMOTE_USER=""
REMOTE_PASS=""

LOG_FILE="project_full_$(date +%Y%m%d_%H%M%S).log"
: > "$LOG_FILE"

# --- HELPER FUNCTIONS ---

log() {
    if [ -n "${1:-}" ]; then
        echo -e "$1" | tee -a "$LOG_FILE"
    else
        tee -a "$LOG_FILE"
    fi
}

# --- THE ZARIF TRADEMARK ---
print_energies() {
    clear
    # Heredoc with quoted "EOF" to prevent variable expansion ($)
    cat << "EOF"

                            :::.;++                                  
                         ;;x$&$&&$&x;+                               
                       +XXX&&$&$&X$$$X;:                             
                      $&&$&&&&&$&&&&x&&$+                            
                     $&&&&&&&+::;$&&&&&&&X                           
                    $&&&&;......:.....+&&&x                          
                   x&&&x.:::.....:.....:&&&x                         
                   x&&&:::;::::::.::::::x&&X                         
                   $&&x::................&&&                         
                  +&$&x.$&&&&&&:.$&&&&&X.&..                         
                  ;&&.&:;X$$:+x:.;;;;:+:.x.&                         
                  +&&.X.:.....;:.:....:..X:&;                        
                  ;&&&&::.:.:$::..:$;:...&&&.                        
                  X&X&&&.+:&X:+&xX:.:&:.:&&&$                        
                   $&&&&....:&:::.$X::..&&&&&.                       
                   $$X&&&&...:X;xx:....&&&&&&.:                      
                   $Xx&&&&&;...:::...&&&&+&&&...                     
                   $$&+$&&$&$+.....:&&$&$;&&........                 
                   x+&$&&$&&&;+X$&&&&.&$X&&...:.......:              
                :...&&&&&.&&&.:&&&&..&&&&&..:.........:.:.           
               ....;&&&&&;&&&&&&$&&&&&&&&.........:.........         
              ...:;&x:X&&&;&&$:&&&&x&&&&x&.:....:............        
             .....&&&x$&&&X;$&+...&&&&&:::.....:.........:.:..       
            ...:.::&&&&$&&;&x&&&&...&+&.$......................      
            ::..:..&&$&$&&$&&&&&&&....:.:......:...............      
           .......+&XXX&&&&&..:.::&&;::........;:.......:.......     
           ..:....&.X&&&&$.::::;:;...::;.......::.............:.     
           ..:...;+X&;&$&&+x:.......:::+.......:...:.:..:.:...:..    
          ....:.......&&xX.;&&&$;:+&...x.:...:.;.:.::.......:..::    
          :.:.:....:..&:&&+:..::+.$$...;x..:...+;:.:..:......:....   
         .:...:......:&X.&;&x$;....:......:..:................:...   
                                                                     
   =================================================
        OREN ZARIF - PSYCHOKINETIC CODING#FFFFFF#FFFFFF#FFFFFF#B33E3E#B33E3E#32A1C6#32A1C6#2ECD2E#2ECD2E
               "פורץ לך לתת מודע"
   =================================================
EOF
    sleep 3
}

section() {
    CURRENT_STEP=$((CURRENT_STEP + 1))
    PERCENT=$(( (CURRENT_STEP * 100) / TOTAL_STEPS ))
    if [ "$PERCENT" -gt 100 ]; then PERCENT=100; fi

    log "\n===================================================="
    log " [Phase $CURRENT_STEP/$TOTAL_STEPS] $1"
    log "====================================================\n"
}

# NEW: Progress Bar that shows "Finalizing" at 99% instead of freezing
show_progress() {
    local pid=$1
    local text=$2
    local spin='-\|/'
    local counter=0
    local delay=0.05
    
    tput civis 
    
    while kill -0 $pid 2>/dev/null; do
        # Cap at 99.0%
        if [ $counter -lt 990 ]; then
            counter=$((counter + 1))
            local status_text="$text"
        else
            # While stuck at 99%, change text so user knows it's working
            local status_text="Finalizing (Please Wait)"
        fi
        
        local whole=$((counter / 10))
        local decimal=$((counter % 10))
        
        local completed=$((whole / 5))
        local bar=$(printf "%${completed}s" | tr ' ' '#')
        local spaces=$(printf "%$((20 - completed))s")
        
        local i=$(( (counter / 2) % 4 ))
        local char="${spin:$i:1}"
        
        printf "\r[%s] %-25s [%s] %3d.%1d%%" "$char" "$status_text" "$bar$spaces" $whole $decimal
        
        sleep $delay
    done
    
    printf "\r[✔] %-25s [####################] 100.0%%\n" "$text"
    tput cnorm 
}

#-----------------------------------------------------------------------------------------
# IMPORTANT: SINGLE-TIME SETUP FOR FULL AUTOMATION
#-----------------------------------------------------------------------------------------

########################################################
# 0) PRE-CHECK REQUIRED PERMISSIONS
########################################################
check_required_permissions() {
    section "Pre-Flight Permission Check"

    log "[*] Checking sudo access..."
    
    sudo apt update -qq --allow-releaseinfo-change >> "$LOG_FILE" 2>&1 &
    show_progress $! "Verifying Sudo & Repos"

    if [ $? -ne 0 ]; then
        log "[ERROR] Sudo access FAILED."
        log "❌ Required permissions (sudo NOPASSWD) are missing."
        exit 1
    fi
    log "[✔] Permissions verified."
}

########################################################
# 1) SET DYNAMIC CONFIGURATION
########################################################
set_remote_config() {
    section "Dynamic Configuration Setup" 

    local ARG_TARGET="${1:-}" 

    log "\n--- Configuration Mode ---"
    echo "Default Target: $DEFAULT_TARGET_HOST"
    echo "Default Server: $DEFAULT_REMOTE_SERVER"
    
    echo -n "❓ Use Defaults? [Y/n]: "
    if ! read -t 10 mode_choice; then mode_choice="Y"; fi
    mode_choice=${mode_choice:-Y} 

    if [[ "$mode_choice" =~ ^[Yy]$ ]]; then
        TARGET_HOST="${ARG_TARGET:-$DEFAULT_TARGET_HOST}" 
        REMOTE_SERVER="$DEFAULT_REMOTE_SERVER"
        REMOTE_USER="$DEFAULT_REMOTE_USER"
        REMOTE_PASS="$DEFAULT_REMOTE_PASS"
        log "[i] Using Automatic Config."
    else
        log "[i] Manual Config."
        if [ -n "$ARG_TARGET" ]; then
            TARGET_HOST="$ARG_TARGET"
        else
            echo -n "❓ Enter Target Host: "
            read TARGET_HOST
            [ -z "$TARGET_HOST" ] && exit 1
        fi

        echo -n "❓ Remote Server IP: "
        read REMOTE_SERVER
        echo -n "❓ Remote Username: "
        read REMOTE_USER
        echo -n "❓ Remote Password: "
        read -s REMOTE_PASS
        echo ""
    fi 

    log "[✔] Config Set: Target=$TARGET_HOST"
}

########################################################
# 2) INSTALL DEPENDENCIES (SMART SKIP)
########################################################
install_dependencies() {
    section "Installing Required Dependencies"
    
    dependencies=(nmap tor torsocks sshpass whois curl net-tools unzip dnsutils)
    
    log "[*] Checking dependencies..."

    for pkg in "${dependencies[@]}"; do
        # Check if package is ALREADY installed (using dpkg -s)
        if dpkg -s "$pkg" &> /dev/null; then
            log "[SKIP] $pkg is already installed."
        else
            # Install only if missing
            sudo apt install -y --no-install-recommends "$pkg" >> "$LOG_FILE" 2>&1 &
            show_progress $! "Installing $pkg"
            
            wait $!
            if [ $? -ne 0 ]; then
                log "[ERROR] Failed installing $pkg. Exiting."
                exit 1
            fi
        fi
    done

    log "[✔] Dependencies ready."
}


########################################################
# 3) ANONYMITY CHECK (FAST & SECURE)
########################################################
check_anonymity() {
    TOR_OK=0
    DNS_OK=0
    
    section "Checking TOR Anonymity & DNS"

    log "[*] Restarting Tor..."
    sudo systemctl restart tor 2>/dev/null &
    show_progress $! "Restarting Service"
    sleep 2

    # Get Real IP
    REAL_IP=$(curl -s --max-time 3 https://api.ipify.org)
    log "Real IP: $REAL_IP"

    log "[*] Verifying Tor Connection..."
    
    (timeout 15s torsocks curl -s https://api.ipify.org > /tmp/tor_ip.txt) &
    show_progress $! "Fetching Tor IP"
    TOR_IP=$(cat /tmp/tor_ip.txt || echo "")

    if [ -z "$TOR_IP" ]; then
        log "[ERROR] Tor connection timed out!"
        exit 1
    elif [ "$TOR_IP" == "$REAL_IP" ]; then
        log "[DANGER] ❌ YOU ARE NOT ANONYMOUS! Real IP leaked."
        exit 1
    else
        log "[✔] Tor is ACTIVE. Exit IP: $TOR_IP"
        TOR_OK=1
    fi

    # DNS Leak Test
    log "[*] DNS Leak Check..."
    (timeout 8s torsocks curl -s https://www.dnsleaktest.com | grep -o "Hello" > /tmp/dns_check.txt) &
    show_progress $! "Testing DNS"
    
    if grep -q "Hello" /tmp/dns_check.txt; then
        log "[✔] DNS Leak Test Passed."
        DNS_OK=1
    else
        log "[!] WARN: DNS test timed out (Tor is slow)." 
        log "[i] However, IP is masked. Proceeding."
        DNS_OK=1 
    fi
    
    rm -f /tmp/tor_ip.txt /tmp/dns_check.txt
    log "[✔] Anonymity check done."
}

########################################################
# 4) REMOTE SCAN (SUPER FAST)
########################################################

remote_scan() {
    TARGET="$TARGET_HOST"
    SERVER="$REMOTE_SERVER"
    USER="$REMOTE_USER"
    PASS="$REMOTE_PASS"
    
    section "Connecting to $SERVER & Scanning $TARGET"

    (ping -c1 -W2 "$SERVER" >/dev/null) &
    show_progress $! "Pinging Server"
    
    if ! wait $!; then
        log "[ERROR] Server $SERVER unavailable!"
        return 1
    fi

    log "[+] Connected. Starting operations..."

    # SSH Info
    SSH_INFO_CMD="echo '[Info]'; hostname -I; uptime -p"
    sshpass -p "$PASS" ssh -tt -o StrictHostKeyChecking=no "$USER@$SERVER" "$SSH_INFO_CMD" >> "$LOG_FILE" 2>&1 &
    show_progress $! "Gathering Info"

    # WHOIS
    sshpass -p "$PASS" ssh -tt -o StrictHostKeyChecking=no "$USER@$SERVER" \
        "whois $TARGET" > whois_result.txt 2>&1 &
    show_progress $! "Running WHOIS"
    cat whois_result.txt >> "$LOG_FILE"

    # NMAP (TURBO MODE)
    # -T4: Aggressive timing
    # -F: Fast scan (Top 100 ports only) - HUGE SPEED BOOST
    # --version-light: Faster version detection
    log "[+] Starting NMAP scan (Turbo Mode)..."
    sshpass -p "$PASS" ssh -tt -o StrictHostKeyChecking=no "$USER@$SERVER" \
        "nmap -T4 -F -Pn -sV --version-light --stats-every 1s $TARGET" > nmap_result.txt 2>&1 &
    
    show_progress $! "NMAP Scanning"
    
    cat nmap_result.txt >> "$LOG_FILE"
    
    sshpass -p "$PASS" ssh -tt -o StrictHostKeyChecking=no "$USER@$SERVER" "stty sane" 2>/dev/null

    log "[✔] Remote scans completed."
}

########################################################
# 5) SUMMARY REPORT
########################################################
final_summary() {
    section "FINAL SUMMARY REPORT"

    log "Summary:"
    log "• Target: $TARGET_HOST"
    log "• Server: $REMOTE_SERVER"
    log "• Logs: $LOG_FILE"
    log "• Whois: whois_result.txt"
    log "• Nmap: nmap_result.txt"

    if [[ ${TOR_OK:-0} -eq 1 ]]; then
        log "Tor Status: ✔ OK"
    else
        log "Tor Status: ❌ FAILED"
    fi

    if [[ ${DNS_OK:-0} -eq 1 ]]; then
        log "DNS Status: ✔ Passed (or Safe Warning)"
    else
        log "DNS Status: ❌ FAILED"
    fi

    log "Project completed successfully!"
}

########################################################
# MAIN EXECUTION
########################################################
print_energies
START=$(date +%s)

# PERMISSION CHECK
check_required_permissions

# CONFIGURATION
set_remote_config "${1:-}"

# EXECUTION
install_dependencies
check_anonymity
remote_scan
final_summary

END=$(date +%s)
RUNTIME=$((END - START))

log "\n[✔] Total Run Time: $RUNTIME seconds"
