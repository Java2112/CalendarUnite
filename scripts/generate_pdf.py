#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Generador Autónomo de PDF en Python Puro para la Documentación Técnica de CalendarUE.
No requiere dependencias externas ni librerías de terceros (funciona con la biblioteca estándar de Python).
"""

import os
import sys
import zlib
import re

PAGE_WIDTH = 595.28   # A4 width in points
PAGE_HEIGHT = 842.0   # A4 height in points
MARGIN_LEFT = 45.0
MARGIN_RIGHT = 45.0
MARGIN_TOP = 50.0
MARGIN_BOTTOM = 50.0
CONTENT_WIDTH = PAGE_WIDTH - MARGIN_LEFT - MARGIN_RIGHT

# Institutional Colors (0.0 to 1.0 RGB)
COLOR_BLUE = (15/255.0, 34/255.0, 140/255.0)       # #0F228C Uniempresarial Blue
COLOR_DARK_BLUE = (10/255.0, 20/255.0, 90/255.0)
COLOR_RED = (217/255.0, 4/255.0, 61/255.0)         # #D9043D Institutional Red
COLOR_GREEN = (21/255.0, 128/255.0, 61/255.0)      # #15803d Green
COLOR_TEXT = (30/255.0, 41/255.0, 59/255.0)        # #1e293b Dark Slate
COLOR_MUTED = (100/255.0, 116/255.0, 139/255.0)    # #64748b Slate
COLOR_BG_LIGHT = (248/255.0, 250/255.0, 252/255.0) # #f8fafc
COLOR_BORDER = (226/255.0, 232/255.0, 240/255.0)   # #e2e8f0
COLOR_WHITE = (1.0, 1.0, 1.0)


def sanitize_text(text: str) -> str:
    """Reemplaza caracteres no soportados por WinAnsiEncoding a equivalentes ASCII legibles."""
    replacements = {
        '→': '->',
        '←': '<-',
        '↔': '<->',
        '•': '*',
        '—': '-',
        '–': '-',
        '“': '"',
        '”': '"',
        '‘': "'",
        '’': "'",
        '…': '...',
        '✓': '[OK]',
        '✔': '[OK]',
        '✕': '[X]',
        '✖': '[X]',
        '©': '(c)',
        '®': '(R)',
        '≥': '>=',
        '≤': '<=',
        '≠': '!=',
        '≈': '~',
        'λ': 'lambda',
        'α': 'alpha',
        'β': 'beta'
    }
    for orig, rep in replacements.items():
        text = text.replace(orig, rep)
    
    # Asegurar que se codifica en latin-1
    res = []
    for ch in text:
        try:
            ch.encode('latin1')
            res.append(ch)
        except UnicodeEncodeError:
            res.append('?')
    return "".join(res)


def escape_pdf_string(text: str) -> str:
    """Escapa caracteres especiales para cadenas literales en PDF."""
    text = sanitize_text(text)
    text = text.replace('\\', '\\\\')
    text = text.replace('(', '\\(')
    text = text.replace(')', '\\)')
    return text


def approximate_text_width(text: str, font_size: float, is_bold: bool = False, is_mono: bool = False) -> float:
    """Calcula el ancho aproximado del texto en puntos según la fuente."""
    if is_mono:
        return len(text) * font_size * 0.60
    factor = 0.54 if is_bold else 0.50
    return len(text) * font_size * factor


def wrap_text(text: str, max_width: float, font_size: float, is_bold: bool = False, is_mono: bool = False) -> list:
    """Divide un texto en múltiples líneas para que quepa en max_width."""
    words = text.split(' ')
    lines = []
    cur_line = []
    
    for word in words:
        test_line = " ".join(cur_line + [word])
        w = approximate_text_width(test_line, font_size, is_bold, is_mono)
        if w <= max_width or not cur_line:
            cur_line.append(word)
        else:
            lines.append(" ".join(cur_line))
            cur_line = [word]
            
    if cur_line:
        lines.append(" ".join(cur_line))
    return lines


class SimplePDF:
    def __init__(self):
        self.pages = []  # Lista de comandos de dibujo por página
        self.current_commands = []
        self.y = PAGE_HEIGHT - MARGIN_TOP
        self.page_number = 0
        
    def new_page(self, is_cover=False):
        if self.current_commands:
            self.pages.append(self.current_commands)
            self.current_commands = []
            
        self.page_number += 1
        self.y = PAGE_HEIGHT - MARGIN_TOP
        
        if not is_cover:
            # Encabezado estándar
            self.draw_rect(MARGIN_LEFT, PAGE_HEIGHT - 38, CONTENT_WIDTH, 1.5, fill=COLOR_BLUE)
            self.draw_text("CalendarUE • Documento Técnico de Arquitectura y Despliegue", 
                           MARGIN_LEFT, PAGE_HEIGHT - 32, font_size=8, font="F1", color=COLOR_MUTED)
            self.draw_text("Uniempresarial", 
                           PAGE_WIDTH - MARGIN_RIGHT - 60, PAGE_HEIGHT - 32, font_size=8, font="F2", color=COLOR_BLUE)
            
            # Pie de página estándar
            self.draw_rect(MARGIN_LEFT, MARGIN_BOTTOM - 15, CONTENT_WIDTH, 0.75, fill=COLOR_BORDER)
            self.draw_text("Fundación Universitaria Empresarial de la Cámara de Comercio de Bogotá", 
                           MARGIN_LEFT, MARGIN_BOTTOM - 26, font_size=8, font="F1", color=COLOR_MUTED)
            self.draw_text(f"Página {self.page_number}", 
                           PAGE_WIDTH - MARGIN_RIGHT - 45, MARGIN_BOTTOM - 26, font_size=8, font="F2", color=COLOR_BLUE)

    def check_space(self, needed_height: float):
        if self.y - needed_height < MARGIN_BOTTOM:
            self.new_page()

    def draw_rect(self, x, y, w, h, fill=None, stroke=None, stroke_width=1.0):
        cmd = []
        if stroke:
            cmd.append(f"{stroke[0]:.3f} {stroke[1]:.3f} {stroke[2]:.3f} RG {stroke_width:.2f} w")
        if fill:
            cmd.append(f"{fill[0]:.3f} {fill[1]:.3f} {fill[2]:.3f} rg")
            
        op = "B" if (fill and stroke) else ("f" if fill else "S")
        cmd.append(f"{x:.2f} {y:.2f} {w:.2f} {h:.2f} re {op}")
        self.current_commands.append("\n".join(cmd))

    def draw_text(self, text, x, y, font_size=10, font="F1", color=COLOR_TEXT):
        escaped = escape_pdf_string(text)
        cmd = [
            "BT",
            f"/{font} {font_size:.1f} Tf",
            f"{color[0]:.3f} {color[1]:.3f} {color[2]:.3f} rg",
            f"{x:.2f} {y:.2f} Td",
            f"({escaped}) Tj",
            "ET"
        ]
        self.current_commands.append("\n".join(cmd))

    def add_cover(self):
        self.new_page(is_cover=True)
        
        # Bloque superior azul institucional
        self.draw_rect(0, PAGE_HEIGHT - 160, PAGE_WIDTH, 160, fill=COLOR_BLUE)
        # Franja roja institucional
        self.draw_rect(0, PAGE_HEIGHT - 170, PAGE_WIDTH, 10, fill=COLOR_RED)
        
        # Título principal en blanco
        self.draw_text("CALENDARUE (CALENDARUNITE)", MARGIN_LEFT, PAGE_HEIGHT - 75, font_size=24, font="F2", color=COLOR_WHITE)
        self.draw_text("SISTEMA INSTITUCIONAL DE GESTIÓN Y CRONOGRAMA UNIVERSITARIO", MARGIN_LEFT, PAGE_HEIGHT - 100, font_size=10, font="F2", color=(0.85, 0.90, 1.0))
        self.draw_text("Fundación Universitaria Empresarial de la Cámara de Comercio de Bogotá", MARGIN_LEFT, PAGE_HEIGHT - 130, font_size=11, font="F1", color=COLOR_WHITE)
        
        self.y = PAGE_HEIGHT - 220
        
        # Subtítulo en portada
        self.draw_text("DOCUMENTO TÉCNICO MAESTRO", MARGIN_LEFT, self.y, font_size=16, font="F2", color=COLOR_BLUE)
        self.y -= 22
        self.draw_text("Arquitectura de Software, Despliegue Multi-Máquina Virtual y Manual de Operaciones", MARGIN_LEFT, self.y, font_size=11, font="F1", color=COLOR_TEXT)
        self.y -= 35
        
        # Cuadro de Ficha Técnica
        box_h = 160
        self.draw_rect(MARGIN_LEFT, self.y - box_h, CONTENT_WIDTH, box_h, fill=COLOR_BG_LIGHT, stroke=COLOR_BORDER)
        self.draw_rect(MARGIN_LEFT, self.y - 25, CONTENT_WIDTH, 25, fill=(0.92, 0.95, 0.98))
        self.draw_text("FICHA TÉCNICA DEL PROYECTO", MARGIN_LEFT + 12, self.y - 17, font_size=10, font="F2", color=COLOR_BLUE)
        
        items = [
            ("Plataforma:", "CalendarUE (CalendarUnite) v2.0 Dual-Stack"),
            ("Institución:", "Uniempresarial - Cámara de Comercio de Bogotá"),
            ("Arquitectura:", "Three-Tier Desacoplada (Frontend, Backend, Database)"),
            ("Entornos Virtuales:", "Debian 12 (Web), CentOS 9 (API), Ubuntu 22.04 (MariaDB/SSL)"),
            ("Gestión de Datos:", "MariaDB 10.x + phpMyAdmin en Modo Seguro HTTPS (SSL)"),
            ("Seguridad:", "Control de Acceso Basado en Roles (RBAC), JWT, bcrypt"),
            ("Fecha de Emisión:", "Noviembre 2026"),
        ]
        
        cy = self.y - 45
        for label, val in items:
            self.draw_text(label, MARGIN_LEFT + 15, cy, font_size=9, font="F2", color=COLOR_BLUE)
            self.draw_text(val, MARGIN_LEFT + 125, cy, font_size=9, font="F1", color=COLOR_TEXT)
            cy -= 18
            
        self.y -= (box_h + 35)
        
        # Resumen ejecutivo breve
        self.draw_text("RESUMEN EJECUTIVO", MARGIN_LEFT, self.y, font_size=12, font="F2", color=COLOR_BLUE)
        self.draw_rect(MARGIN_LEFT, self.y - 4, 120, 2, fill=COLOR_RED)
        self.y -= 18
        
        summary = (
            "Este documento consolida la totalidad del diseño de ingeniería, arquitectura de micro-servidores, "
            "implementación de la base de datos relacional y configuración de redes implementada para CalendarUE. "
            "Incluye el detalle del backend en Node.js/Express bajo arquitectura limpia, la SPA de Angular 18 con Signals, "
            "el servidor web Nginx como reverse proxy, la configuración SSL/TLS en phpMyAdmin y la matriz de seguridad RBAC."
        )
        for line in wrap_text(summary, CONTENT_WIDTH, 9.5):
            self.draw_text(line, MARGIN_LEFT, self.y, font_size=9.5, font="F1", color=COLOR_TEXT)
            self.y -= 14
            
        # Pie de portada
        self.draw_rect(MARGIN_LEFT, 50, CONTENT_WIDTH, 1, fill=COLOR_BORDER)
        self.draw_text("Confidencial y de Uso Exclusivo • Uniempresarial • Bogotá D.C., Colombia", MARGIN_LEFT, 35, font_size=8, font="F1", color=COLOR_MUTED)

    def add_heading_1(self, text):
        self.check_space(55)
        self.y -= 15
        self.draw_text(text, MARGIN_LEFT, self.y, font_size=14, font="F2", color=COLOR_BLUE)
        self.y -= 5
        self.draw_rect(MARGIN_LEFT, self.y, CONTENT_WIDTH, 1.5, fill=COLOR_BLUE)
        self.draw_rect(MARGIN_LEFT, self.y, 45, 2.5, fill=COLOR_RED)
        self.y -= 15

    def add_heading_2(self, text):
        self.check_space(40)
        self.y -= 10
        self.draw_text(text, MARGIN_LEFT, self.y, font_size=11.5, font="F2", color=COLOR_BLUE)
        self.y -= 4
        self.draw_rect(MARGIN_LEFT, self.y, 80, 1.0, fill=COLOR_RED)
        self.y -= 12

    def add_heading_3(self, text):
        self.check_space(30)
        self.y -= 8
        self.draw_text(text, MARGIN_LEFT, self.y, font_size=10, font="F2", color=COLOR_TEXT)
        self.y -= 10

    def add_paragraph(self, text):
        lines = wrap_text(text, CONTENT_WIDTH, 9.5)
        for line in lines:
            self.check_space(14)
            self.draw_text(line, MARGIN_LEFT, self.y, font_size=9.5, font="F1", color=COLOR_TEXT)
            self.y -= 13
        self.y -= 4

    def add_bullet(self, text, level=0):
        indent = MARGIN_LEFT + (level * 15)
        bullet_text = "• "
        lines = wrap_text(text, CONTENT_WIDTH - (level * 15) - 15, 9.5)
        for i, line in enumerate(lines):
            self.check_space(13)
            if i == 0:
                self.draw_text(bullet_text, indent, self.y, font_size=9.5, font="F2", color=COLOR_RED)
            self.draw_text(line, indent + 12, self.y, font_size=9.5, font="F1", color=COLOR_TEXT)
            self.y -= 13
        self.y -= 2

    def add_callout(self, title, text):
        lines = wrap_text(text, CONTENT_WIDTH - 24, 9.0)
        box_h = 24 + (len(lines) * 12.5)
        self.check_space(box_h + 10)
        
        self.draw_rect(MARGIN_LEFT, self.y - box_h, CONTENT_WIDTH, box_h, fill=COLOR_BG_LIGHT, stroke=COLOR_BORDER)
        self.draw_rect(MARGIN_LEFT, self.y - box_h, 4, box_h, fill=COLOR_BLUE)
        
        self.draw_text(title, MARGIN_LEFT + 12, self.y - 14, font_size=9.5, font="F2", color=COLOR_BLUE)
        cy = self.y - 28
        for line in lines:
            self.draw_text(line, MARGIN_LEFT + 12, cy, font_size=9.0, font="F1", color=COLOR_TEXT)
            cy -= 12.5
        self.y -= (box_h + 10)

    def add_code_block(self, code_text):
        raw_lines = code_text.strip().split('\n')
        box_h = 14 + (len(raw_lines) * 11.5)
        self.check_space(box_h + 8)
        
        self.draw_rect(MARGIN_LEFT, self.y - box_h, CONTENT_WIDTH, box_h, fill=(0.12, 0.15, 0.20), stroke=(0.2, 0.25, 0.3))
        self.draw_rect(MARGIN_LEFT, self.y - box_h, 3, box_h, fill=COLOR_RED)
        
        cy = self.y - 14
        for rline in raw_lines:
            truncated = rline[:82]
            self.draw_text(truncated, MARGIN_LEFT + 10, cy, font_size=8.0, font="F3", color=(0.90, 0.95, 1.0))
            cy -= 11.5
        self.y -= (box_h + 8)

    def add_table(self, headers, rows, col_widths=None):
        if not col_widths:
            col_widths = [CONTENT_WIDTH / len(headers)] * len(headers)
            
        row_h = 18
        header_h = 20
        total_h = header_h + (len(rows) * row_h)
        self.check_space(min(total_h, 120))
        
        # Encabezado
        self.draw_rect(MARGIN_LEFT, self.y - header_h, CONTENT_WIDTH, header_h, fill=COLOR_BLUE)
        cur_x = MARGIN_LEFT
        for i, h in enumerate(headers):
            self.draw_text(h, cur_x + 6, self.y - 14, font_size=8.5, font="F2", color=COLOR_WHITE)
            cur_x += col_widths[i]
        self.y -= header_h
        
        # Filas
        for r_idx, row in enumerate(rows):
            self.check_space(row_h + 5)
            bg = (0.97, 0.98, 0.99) if r_idx % 2 == 1 else COLOR_WHITE
            self.draw_rect(MARGIN_LEFT, self.y - row_h, CONTENT_WIDTH, row_h, fill=bg, stroke=COLOR_BORDER)
            
            cur_x = MARGIN_LEFT
            for c_idx, cell in enumerate(row):
                val = str(cell)
                truncated = val[:int(col_widths[c_idx] / 5.2)]
                self.draw_text(truncated, cur_x + 6, self.y - 13, font_size=8.0, font="F1", color=COLOR_TEXT)
                cur_x += col_widths[c_idx]
            self.y -= row_h
        self.y -= 8

    def build_pdf_bytes(self) -> bytes:
        if self.current_commands:
            self.pages.append(self.current_commands)
            self.current_commands = []
            
        total_pages = len(self.pages)
        objects = []
        
        # Objeto 1: Catalog
        objects.append(b"<< /Type /Catalog /Pages 2 0 R >>")
        
        # Objeto 2: Pages container (será completado abajo)
        page_obj_ids = [3 + (i * 2) for i in range(total_pages)]
        kids_str = " ".join([f"{pid} 0 R" for pid in page_obj_ids])
        objects.append(f"<< /Type /Pages /Kids [{kids_str}] /Count {total_pages} >>".encode('latin1'))
        
        # Fuentes estándar integradas (Type 1)
        font_f1 = b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>"
        font_f2 = b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>"
        font_f3 = b"<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>"
        
        # Construir páginas y contenidos
        # Objeto 3: Page 1, Objeto 4: Content 1, etc.
        f1_id = 3 + (total_pages * 2)
        f2_id = f1_id + 1
        f3_id = f2_id + 1
        
        font_res_str = f"/Font << /F1 {f1_id} 0 R /F2 {f2_id} 0 R /F3 {f3_id} 0 R >>"
        
        for i, p_cmds in enumerate(self.pages):
            content_stream = "\n".join(p_cmds).encode('latin1', errors='replace')
            compressed = zlib.compress(content_stream)
            
            content_id = 4 + (i * 2)
            page_dict = (
                f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {PAGE_WIDTH:.2f} {PAGE_HEIGHT:.2f}] "
                f"/Resources << {font_res_str} >> "
                f"/Contents {content_id} 0 R >>"
            ).encode('latin1')
            objects.append(page_dict)
            
            content_dict = (
                f"<< /Length {len(compressed)} /Filter /FlateDecode >>\nstream\n"
            ).encode('latin1') + compressed + b"\nendstream"
            objects.append(content_dict)
            
        # Agregar fuentes a la lista de objetos
        objects.append(font_f1)
        objects.append(font_f2)
        objects.append(font_f3)
        
        # Ensamblar archivo PDF completo con tabla xref
        pdf_out = bytearray(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n")
        offsets = []
        
        for i, obj in enumerate(objects):
            offsets.append(len(pdf_out))
            obj_num = i + 1
            pdf_out.extend(f"{obj_num} 0 obj\n".encode('latin1'))
            pdf_out.extend(obj)
            pdf_out.extend(b"\nendobj\n")
            
        xref_offset = len(pdf_out)
        pdf_out.extend(f"xref\n0 {len(objects) + 1}\n".encode('latin1'))
        pdf_out.extend(b"0000000000 65535 f \n")
        for off in offsets:
            pdf_out.extend(f"{off:010d} 00000 n \n".encode('latin1'))
            
        pdf_out.extend(
            f"trailer\n<< /Size {len(objects) + 1} /Root 1 0 R >>\n"
            f"startxref\n{xref_offset}\n%%EOF\n".encode('latin1')
        )
        return bytes(pdf_out)


def build_full_document():
    doc = SimplePDF()
    
    # 1. Portada Institucional
    doc.add_cover()
    
    # 2. Página de Inicio de Contenido
    doc.new_page()
    
    # -------------------------------------------------------------
    # SECCIÓN 1: INTRODUCCIÓN Y PROPÓSITO
    # -------------------------------------------------------------
    doc.add_heading_1("1. INTRODUCCIÓN Y VISIÓN INSTITUCIONAL")
    doc.add_paragraph(
        "CalendarUE (CalendarUnite) es una solución tecnológica desarrollada como portal unificado de gestión "
        "para la Fundación Universitaria Empresarial de la Cámara de Comercio de Bogotá (Uniempresarial). "
        "El objetivo principal es resolver la fragmentación operativa en la divulgación de eventos, la asignación "
        "de espacios físicos universitarios, la entrega de documentos normativos y el agendamiento del servicio de apoyo psicológico."
    )
    doc.add_paragraph(
        "El proyecto se diseñó bajo una arquitectura desacoplada de alto rendimiento y estricta seguridad por roles (RBAC). "
        "Cada componente opera en entornos virtualizados independientes con el fin de emular fielmente un entorno "
        "de producción empresarial en la nube o en centros de datos locales."
    )
    
    # -------------------------------------------------------------
    # SECCIÓN 2: ARQUITECTURA THREE-TIER MULTI-MÁQUINA
    # -------------------------------------------------------------
    doc.add_heading_1("2. ARQUITECTURA DE DESPLIEGUE MULTI-MÁQUINA (THREE-TIER)")
    doc.add_paragraph(
        "La plataforma está particionada en tres máquinas virtuales gestionadas con Vagrant y Oracle VirtualBox. "
        "Cada nodo ejecuta una versión específica de Linux adaptada a su responsabilidad dentro de la pila:"
    )
    
    doc.add_table(
        headers=["Máquina", "Sistema Operativo", "IP Host-Only", "Puertos Host", "Responsabilidad Principal"],
        rows=[
            ["frontend", "Debian 12 Bookworm", "192.168.56.30", "8088 (guest 8088)", "Servidor Nginx en puerto 8088, entrega SPA Angular, Reverse Proxy"],
            ["backend", "CentOS 9 Stream", "192.168.56.20", "4000 (guest 4000)", "Node.js 20 Express API en puerto 4000, lógica de negocio, multer"],
            ["db", "Ubuntu 22.04 LTS", "192.168.56.10", "3307, 8443 (SSL)", "MariaDB en puerto 3307 con usuario kuiner, phpMyAdmin en HTTPS con SSL"]
        ],
        col_widths=[65, 105, 85, 90, 160]
    )
    
    doc.add_heading_2("2.1. Conectividad y Esquema de Redes")
    doc.add_paragraph(
        "1. Red Privada Interna (192.168.56.0/24): Proporciona un canal host-only cerrado y seguro donde el backend "
        "se comunica directamente con MariaDB en el puerto 3307 y Nginx redirige el tráfico hacia el backend en el puerto 4000."
    )
    doc.add_paragraph(
        "2. Red Pública Puente (Bridged Mode): Asigna una IP dinámica provista por el router Wi-Fi a las máquinas "
        "de base de datos y frontend, permitiendo que cualquier dispositivo (como teléfonos móviles) acceda a la plataforma."
    )
    doc.add_paragraph(
        "3. Reverse Proxy Nginx: Centraliza todas las peticiones web en el puerto no predeterminado 8088. Las llamadas a /api/ son proxificadas "
        "a la máquina CentOS (192.168.56.20:4000) y los recursos a /uploads/, eliminando problemas de CORS."
    )
    
    # -------------------------------------------------------------
    # SECCIÓN 3: CAPA DE BASE DE DATOS (UBUNTU 22.04)
    # -------------------------------------------------------------
    doc.add_heading_1("3. CAPA DE BASE DE DATOS Y PERSISTENCIA (UBUNTU 22.04 LTS)")
    doc.add_paragraph(
        "La base de datos relacional se gestiona en MariaDB Server 10.x bajo el esquema 'calendarunite'. "
        "Todas las tablas utilizan el motor transaccional InnoDB con codificación utf8mb4 para garantizar integridad referencial."
    )
    
    doc.add_table(
        headers=["Tabla", "Propósito", "Clave Primaria", "Relaciones Foráneas"],
        rows=[
            ["user", "Usuarios institucionales (Admin, Bienestar, Lider)", "id_user (AI)", "Ninguna"],
            ["site", "Catálogo de espacios físicos y aulas del campus", "id_site (AI)", "Ninguna"],
            ["event", "Cronograma de actividades y eventos universitarios", "id_event (AI)", "id_site (site), id_in_charge (user)"],
            ["psychologist_meeting", "Citas clínicas de salud y bienestar", "id_registration", "id_user opcional"],
            ["attached_file", "Metadatos de documentos y reglamentos", "id_attached (AI)", "id_user (user)"]
        ],
        col_widths=[110, 195, 95, 105]
    )
    
    doc.add_heading_2("3.1. phpMyAdmin en Modo Seguro (HTTPS / SSL)")
    doc.add_paragraph(
        "Para garantizar la administración segura de la base de datos sin comprometer credenciales en texto plano:"
    )
    doc.add_bullet("Generación con OpenSSL de una llave RSA de 2048 bits y un certificado X.509 autofirmado (calendarue-ssl.crt).")
    doc.add_bullet("VirtualHost Apache2 en puerto 443 con SSLEngine habilitado apuntando a /usr/share/phpmyadmin.")
    doc.add_bullet("Redirección forzosa en puerto 80 (HTTP) mediante directiva 'Redirect permanent / https://192.168.56.10/phpmyadmin'.")
    doc.add_bullet("Configuración de bind-address = 0.0.0.0 en 50-server.cnf para autorizar consultas remotas del backend.")

    # -------------------------------------------------------------
    # SECCIÓN 4: CAPA DE BACKEND (CENTOS 9 STREAM)
    # -------------------------------------------------------------
    doc.add_heading_1("4. CAPA DE BACKEND Y API REST (CENTOS 9 STREAM)")
    doc.add_paragraph(
        "El backend está implementado en TypeScript sobre Node.js 20 LTS siguiendo principios de Arquitectura Hexagonal (Ports & Adapters). "
        "Esta estructura desacopla completamente el núcleo de negocio de la base de datos y del servidor web Express."
    )
    
    doc.add_heading_2("4.1. Abstracción Unificada de Base de Datos")
    doc.add_paragraph(
        "El módulo infrastructure/config/database.ts normaliza las diferencias entre PostgreSQL y MariaDB/MySQL:"
    )
    doc.add_bullet("Conversión automática de placeholders posicionales ($1, $2) a signos de interrogación (?).")
    doc.add_bullet("Serialización JSON automática para parámetros que sean arrays de JavaScript (solucionando el bug de link_virtual).")
    doc.add_bullet("Mapeo universal de insertId en el objeto res.rows[0] para emular el comportamiento de RETURNING id_event.")

    doc.add_heading_2("4.2. Demonio en systemd (calendarunite-backend.service)")
    doc.add_paragraph(
        "El backend se ejecuta como un servicio del sistema operativo en CentOS 9. Cuenta con directivas Restart=always "
        "y RestartSec=5 para recuperarse automáticamente ante caídas imprevistas o reinicios de la máquina virtual."
    )

    doc.add_heading_2("4.3. Almacenamiento Local de Archivos (multer)")
    doc.add_paragraph(
        "Los archivos PDF y reglamentos subidos por los administradores y líderes no se guardan en servicios externos "
        "sino en el disco local de la máquina virtual (/opt/calendarunite/backend/uploads/). Son expuestos vía HTTP estático."
    )

    # -------------------------------------------------------------
    # SECCIÓN 5: CAPA DE FRONTEND (DEBIAN 12 BOOKWORM)
    # -------------------------------------------------------------
    doc.add_heading_1("5. CAPA DE FRONTEND Y EXPERIENCIA DE USUARIO (DEBIAN 12)")
    doc.add_paragraph(
        "La interfaz web fue construida con Angular 18 usando Standalone Components y Signals Reactivas. "
        "El tamaño del bundle compilado final es de tan solo 516 KB, optimizado para conexiones de bajo ancho de banda."
    )
    doc.add_bullet("Paleta Institucional: Azul #0F228C (primario), Rojo #D9043D (acento), Verde #15803d (éxito).")
    doc.add_bullet("Detección dinámica de URL en api.config.ts: Si se entra desde celular o red local, usa /api en lugar de localhost.")
    doc.add_bullet("Nginx Web Server: Sirve la SPA con directiva try_files y gestiona el reverse proxy para API y uploads.")

    # -------------------------------------------------------------
    # SECCIÓN 6: MATRIZ DE ROLES Y CONTROL DE ACCESO (RBAC)
    # -------------------------------------------------------------
    doc.add_heading_1("6. MATRIZ DE SEGURIDAD Y CONTROL DE ACCESO (RBAC)")
    doc.add_paragraph(
        "El sistema valida permisos tanto en la interfaz de Angular (ocultando componentes y botones) como en el backend Express "
        "mediante los middlewares authMiddleware y requireRoles(). Si un usuario no autorizado intenta alterar datos vía API, recibe HTTP 403."
    )
    
    doc.add_table(
        headers=["Módulo / Acción", "Público / Estudiante", "Líder Estudiantil", "Bienestar Univ.", "Administrador"],
        rows=[
            ["Ver cronograma e inscribirse", "Permitido", "Permitido", "Permitido", "Permitido"],
            ["Crear actividades/eventos", "Denegado", "Permitido", "Permitido", "Permitido"],
            ["Editar / Eliminar actividades", "Denegado", "Solo las propias", "Solo las propias", "Todas"],
            ["Ver y descargar recursos", "Permitido", "Permitido", "Permitido", "Permitido"],
            ["Subir recursos al servidor", "Denegado", "Permitido", "Permitido", "Permitido"],
            ["Solicitar cita psicológica", "Permitido", "Permitido", "Permitido", "Permitido"],
            ["Atender / Editar citas psicología", "Denegado", "Denegado (Privado)", "Permitido", "Permitido"],
            ["Ver catálogo de lugares campus", "Permitido", "Permitido (Lectura)", "Permitido", "Permitido"],
            ["Crear / Editar / Eliminar lugares", "Denegado", "DENEGADO (Solo Lectura)", "PERMITIDO (CRUD)", "PERMITIDO (CRUD)"],
            ["Gestión de usuarios del sistema", "Denegado", "Denegado", "Denegado", "PERMITIDO (Exclusivo)"]
        ],
        col_widths=[140, 85, 95, 95, 90]
    )

    doc.add_callout(
        "REGLA DE NEGOCIO EN LUGARES (Opción 2 Aplicada):",
        "Los Líderes Estudiantiles pueden consultar los lugares físicos (aulas, auditorios) para seleccionarlos "
        "al registrar sus eventos, pero no pueden alterar la planta física de la universidad. Solo Admin y Bienestar "
        "pueden crear, modificar o eliminar espacios físicos."
    )

    # -------------------------------------------------------------
    # SECCIÓN 7: PROBLEMAS RESUELTOS DURANTE LA INGENIERÍA
    # -------------------------------------------------------------
    doc.add_heading_1("7. PROBLEMAS CRÍTICOS ENCONTRADOS Y SOLUCIONES")
    
    doc.add_heading_2("7.1. Error de Sintaxis SQL en MariaDB al Crear Eventos")
    doc.add_paragraph(
        "Al crear un evento, el campo link_virtual viajaba como un array vacío []. El driver mysql2 interpretaba el array "
        "como una lista para cláusulas IN, generando un espacio vacío 'VALUES (..., , 'Hola', ...)' que MariaDB rechazaba. "
        "Se resolvió con serialización JSON obligatoria de arrays y mapeo de insertId para reemplazar la cláusula RETURNING."
    )

    doc.add_heading_2("7.2. Conflicto de Enlaces Simbólicos en VirtualBox")
    doc.add_paragraph(
        "Las carpetas compartidas NTFS de Windows bloqueaban la creación de symlinks en Linux (/vagrant y /var/www). "
        "La solución fue compilar y ejecutar el proyecto desde el directorio nativo ext4 /opt/calendarunite/ tanto en CentOS como en Debian."
    )

    doc.add_heading_2("7.3. Conectividad Externa desde Dispositivos Móviles")
    doc.add_paragraph(
        "El código frontend consumía de forma fija http://localhost:3000. Al abrir la app desde celulares, estos buscaban "
        "la API en su propio localhost y fallaban. Se resolvió con detección de hostname en api.config.ts y reverse proxy en Nginx."
    )

    # -------------------------------------------------------------
    # SECCIÓN 8: MANUAL DE OPERACIONES Y COMANDOS
    # -------------------------------------------------------------
    doc.add_heading_1("8. MANUAL DE OPERACIONES Y COMANDOS")
    
    doc.add_heading_2("8.1. Gestión de Máquinas con Vagrant")
    doc.add_code_block(
        "# Iniciar todo el laboratorio multi-máquina\n"
        "vagrant up\n\n"
        "# Consultar estado de los nodos\n"
        "vagrant status\n\n"
        "# Apagar las máquinas limpiamente\n"
        "vagrant halt"
    )

    doc.add_heading_2("8.2. Despliegue de Cambios en Caliente")
    doc.add_code_block(
        "# Actualizar Backend en CentOS 9:\n"
        "vagrant ssh backend -c \"sudo cp -rf /var/www/backend/dist /opt/calendarunite/backend/ && sudo systemctl restart calendarunite-backend\"\n\n"
        "# Actualizar Frontend en Debian 12:\n"
        "vagrant ssh frontend -c \"sudo cp -r /var/www/frontend/dist/CalendarUnite/browser/* /var/www/html/calendarue/ && sudo systemctl restart nginx\""
    )

    doc.add_heading_2("8.3. Directorio de Accesos y Credenciales Maestras")
    doc.add_table(
        headers=["Servicio / Rol", "URL o Punto de Entrada", "Usuario / Correo", "Contraseña"],
        rows=[
            ["Plataforma CalendarUE", "http://localhost:8088 (o IP Debian:8088)", "-", "-"],
            ["phpMyAdmin (HTTPS SSL)", "https://localhost:8443/phpmyadmin", "kuiner", "Kuiner610*"],
            ["Backend Express API", "http://localhost:4000/api", "-", "-"],
            ["Base de Datos MariaDB", "192.168.56.10:3307", "kuiner", "Kuiner610*"],
            ["Rol Administrador", "Login CalendarUE", "admin@unite.edu.co", "admin123"],
            ["Rol Bienestar Univ.", "Login CalendarUE", "bienestar@unite.edu.co", "bienestar123"],
            ["Rol Líder Estudiantil", "Login CalendarUE", "lider@unite.edu.co", "lider123"]
        ],
        col_widths=[120, 160, 125, 100]
    )
    
    return doc.build_pdf_bytes()


if __name__ == '__main__':
    output_path = os.path.join(os.path.dirname(__file__), '..', 'DOCUMENTACION_CALENDARUNITE.pdf')
    output_path = os.path.abspath(output_path)
    
    print(f"Generando documento PDF oficial en: {output_path}...")
    pdf_data = build_full_document()
    
    with open(output_path, 'wb') as f:
        f.write(pdf_data)
        
    print(f"¡PDF generado exitosamente! Tamaño: {len(pdf_data)} bytes.")
