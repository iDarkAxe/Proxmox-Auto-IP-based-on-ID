#!/bin/bash

# --- CONFIGURATION ---
SUBNET="192.168.1"
GATEWAY="192.168.1.1"
BRIDGE="vmbr0"
# ---------------------

change_ip_lxc() {
	local container_id=$1
	local new_ip="$SUBNET.$container_id/24"
	local new_gw="$GATEWAY"

	echo "Updating LXC $container_id to IP $new_ip with gateway $new_gw..."
	pct set $container_id -net0 name=eth0,bridge=$BRIDGE,ip=$new_ip,gw=$new_gw
}

# On applique la config IP via cloud-init
change_ip_vm() {
	local vm_id=$1
	local new_ip="$SUBNET.$vm_id/24"
	local new_gw="$GATEWAY"

	echo "Updating VM $vm_id to IP $new_ip with gateway $new_gw..."
	qm set $vm_id --ipconfig0 ip=$new_ip,gw=$new_gw
    qm cloudinit update $vm
}

change_all_ips_lxc() {
	echo "--- Début de l'attribution des IPs par ID ---"
	echo "Traitement de tous les Containers LXC..."
	for container in $(pct list | awk 'NR>1 {print $1}'); do
		change_ip_lxc $container
	done
	echo "--- Terminé ! ---"
}

change_all_ips_vm() {
	echo "--- Début de l'attribution des IPs par ID ---"
	echo "Traitement de toutes les VMs (Cloud-Init)..."
	for vm in $(qm list | awk 'NR>1 {print $1}'); do
		change_ip_vm $vm
	done
	echo "--- Terminé ! ---"
	echo "Note : Pour les VM, redémarrez-les pour que Cloud-Init applique l'IP."
}

ip_print () {
	echo -e "${GREEN}=== IPs actuelles des Containers LXC ===${NC}"
	pct list
	echo -e "${GREEN}=== IPs actuelles des VMs (Cloud-Init) ===${NC}"
	qm list
}

ip_print_help() {
	echo -e "${GREEN}Usage: ip-manager [lxc|vm|all|stop|help]${NC}"
	echo -e "${GREEN}  lxc  : Appliquer les IPs aux Containers LXC${NC}"
	echo -e "${GREEN}  vm   : Appliquer les IPs aux VMs (Cloud-Init)${NC}"
	echo -e "${GREEN}  all  : Appliquer les IPs à tous (LXC + VM)${NC}"
	echo -e "${GREEN}  stop : Afficher les PIDs de tailscaled et le status de Tailscale${NC}"
	echo -e "${GREEN}  help : Afficher cette aide${NC}"
}

ip-manager() {
    case "${1}" in
        lxc)
            change_all_ips_lxc
            ;;
        vm)
            change_all_ips_vm
            ;;
        all)
            change_all_ips_lxc
			change_all_ips_vm
            ;;
        stop)
            ;;
        help)
            ip_print_help
            ;;
        *)
            echo -e "${RED}Unknown command${NC}"
            ip_print_help
            ;;
    esac
}

if [ "$1" == "" ]; then
	ip_print_help
else
	ip-manager $1
fi
