Vagrant.configure("2") do |config|

  # ------------------------------------------------------------------
  # Configuración global del proveedor VirtualBox
  # ------------------------------------------------------------------
  config.vm.provider "virtualbox" do |vb|
    vb.gui = false
    vb.linked_clone = true
  end

  # ==================================================================
  # 1. MÁQUINA DE BASE DE DATOS: UBUNTU 22.04 LTS
  # ==================================================================
  config.vm.define "db" do |db|
    db.vm.box = "ubuntu/jammy64"
    db.vm.hostname = "db-calendarue"
    
    # Red privada interna para comunicación entre VMs
    db.vm.network "private_network", ip: "192.168.56.10"
    
    # Red pública (Modo Puente / Bridged): Conecta la máquina directamente a tu router Wi-Fi
    # para que cualquier celular u otro PC entre directamente con la IP de la VM
    db.vm.network "public_network"
    
    # Redirección de puertos para acceso desde el host (Windows) y otros dispositivos en la red
    # Puerto HTTPS 443 para phpMyAdmin en modo seguro
    db.vm.network "forwarded_port", guest: 443, host: 8443, host_ip: "0.0.0.0", auto_correct: true
    db.vm.network "forwarded_port", guest: 80, host: 8081, host_ip: "0.0.0.0", auto_correct: true
    db.vm.network "forwarded_port", guest: 3306, host: 3306, host_ip: "0.0.0.0", auto_correct: true

    db.vm.provider "virtualbox" do |vb|
      vb.name = "CalendarUE_DB_Ubuntu"
      vb.memory = "1024"
      vb.cpus = 1
    end

    db.vm.provision "shell" do |s|
      s.path = "scripts/db/setup.sh"
      s.binary = false
    end
  end

  # ==================================================================
  # 2. MÁQUINA DE BACKEND: CENTOS 9 STREAM
  # ==================================================================
  config.vm.define "backend" do |backend|
    backend.vm.box = "generic/centos9s"
    backend.vm.hostname = "backend-calendarue"
    
    # Red privada interna
    backend.vm.network "private_network", ip: "192.168.56.20"
    
    # Redirección de puerto para probar la API
    backend.vm.network "forwarded_port", guest: 3000, host: 3000, host_ip: "0.0.0.0", auto_correct: true
    
    # Carpeta compartida con el código fuente del backend
    backend.vm.synced_folder "./backend", "/var/www/backend"

    backend.vm.provider "virtualbox" do |vb|
      vb.name = "CalendarUE_Backend_CentOS9"
      vb.memory = "1536"
      vb.cpus = 1
    end

    backend.vm.provision "shell" do |s|
      s.path = "scripts/backend/setup.sh"
      s.binary = false
    end
  end

  # ==================================================================
  # 3. MÁQUINA DE FRONTEND: DEBIAN 12 (BOOKWORM)
  # ==================================================================
  config.vm.define "frontend" do |frontend|
    frontend.vm.box = "debian/bookworm64"
    frontend.vm.hostname = "frontend-calendarue"
    
    # Red privada interna
    frontend.vm.network "private_network", ip: "192.168.56.30"
    
    # Red pública (Modo Puente / Bridged): Conecta la máquina directamente a tu router Wi-Fi
    # para que cualquier celular u otro PC entre directamente con la IP de la VM
    frontend.vm.network "public_network"
    
    # Redirección de puerto 80 a 8080 en el Host accesible desde la red local
    frontend.vm.network "forwarded_port", guest: 80, host: 8080, host_ip: "0.0.0.0", auto_correct: true
    
    # Carpeta compartida con el código fuente del frontend
    frontend.vm.synced_folder "./frontend", "/var/www/frontend"

    frontend.vm.provider "virtualbox" do |vb|
      vb.name = "CalendarUE_Frontend_Debian"
      vb.memory = "1024"
      vb.cpus = 1
    end

    # Aprovisionamiento automático de Nginx, despliegue y reverse proxy
    frontend.vm.provision "shell" do |s|
      s.path = "scripts/frontend/setup.sh"
      s.binary = false
    end
  end

  # ==================================================================
  # 4. MÁQUINA ADICIONAL DOCKER HOST: UBUNTU 22.04 LTS (192.168.56.40)
  # Levantar bajo demanda con: vagrant up docker
  # (autostart: false evita choque de puertos con las 3 VMs tradicionales)
  # ==================================================================
  config.vm.define "docker", autostart: false do |docker|
    docker.vm.box = "ubuntu/jammy64"
    docker.vm.hostname = "docker-calendarue"

    # Red privada interna y puente Wi-Fi para acceso desde móviles
    docker.vm.network "private_network", ip: "192.168.56.40"
    docker.vm.network "public_network"

    # Puertos expuestos hacia el Host (Windows)
    docker.vm.network "forwarded_port", guest: 8088, host: 8088, host_ip: "0.0.0.0", auto_correct: true
    docker.vm.network "forwarded_port", guest: 4000, host: 4000, host_ip: "0.0.0.0", auto_correct: true
    docker.vm.network "forwarded_port", guest: 3307, host: 3307, host_ip: "0.0.0.0", auto_correct: true

    docker.vm.synced_folder ".", "/vagrant"

    docker.vm.provider "virtualbox" do |vb|
      vb.name = "CalendarUE_Docker_Ubuntu"
      vb.memory = "2048"
      vb.cpus = 2
    end

    # Aprovisionamiento automático de Docker Engine, Docker Compose y contenedores
    docker.vm.provision "shell" do |s|
      s.path = "scripts/docker/setup.sh"
      s.binary = false
    end
  end

end
