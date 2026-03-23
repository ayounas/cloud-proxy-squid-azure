#!/usr/bin/env python3
import os
import glob
import sys
import argparse

def read_file(path):
    with open(path, 'r') as f:
        return f.read().strip()

def concat_files(directory, prefix=""):
    files = sorted(glob.glob(os.path.join(directory, '*')))
    content = []
    for f in files:
        if os.path.isfile(f):
            content.append(f"# --- Fragment: {os.path.basename(f)} ---")
            lines = read_file(f).split('\n')
            for line in lines:
                if line.strip() and not line.startswith('#'):
                    content.append(f"{prefix}{line}")
                elif line.strip():
                    content.append(line)
            content.append("")
    return '\n'.join(content)

def main():
    parser = argparse.ArgumentParser(description="Render Squid Configuration from fragments.")
    parser.add_argument("--template", required=True, help="Path to squid.conf.template")
    parser.add_argument("--ports-dir", required=True, help="Path to ports ACL fragments")
    parser.add_argument("--dest-dir", required=True, help="Path to destinations ACL fragments")
    parser.add_argument("--allow-dir", required=True, help="Path to allow rules fragments")
    parser.add_argument("--deny-dir", required=True, help="Path to deny rules fragments")
    parser.add_argument("--output", required=True, help="Path to output resulting squid.conf")
    
    args = parser.parse_args()
    
    template = read_file(args.template)
    
    # 1. Gather ports
    ports_content = ""
    port_files = sorted(glob.glob(os.path.join(args.ports_dir, '*')))
    for pf in port_files:
        if os.path.isfile(pf):
            ports_content += f"# {os.path.basename(pf)}\n"
            for line in read_file(pf).split('\n'):
                if line.strip() and not line.startswith('#'):
                    ports_content += f"acl Safe_ports port {line.strip()}\n"
                    ports_content += f"acl SSL_ports port {line.strip()}\n"

    # 2. Gather destinations (domain lists)
    dest_content = ""
    dest_files = sorted(glob.glob(os.path.join(args.dest_dir, '*')))
    for df in dest_files:
        if os.path.isfile(df):
            name = os.path.splitext(os.path.basename(df))[0]
            # Use dstdomain for domain matching
            dest_content += f"acl dest_{name} dstdomain \"{df}\"\n"

    # 3. Gather allow and deny rules (combine them and sort by filename prefix)
    rules_dir = "/tmp/squid_rules_combined"
    os.makedirs(rules_dir, exist_ok=True)
    
    rule_files = []
    for d, prefix in [(args.allow_dir, 'allow'), (args.deny_dir, 'deny')]:
        for f in glob.glob(os.path.join(d, '*')):
            if os.path.isfile(f):
                rule_files.append((os.path.basename(f), f, prefix))
                
    rule_files.sort(key=lambda x: x[0]) # natural sort based on filename e.g. 10-..., 20-...
    
    rules_content = ""
    for base, path, prefix in rule_files:
        rules_content += f"# --- Rule: {base} ({prefix}) ---\n"
        rules_content += read_file(path) + "\n\n"

    # Render
    result = template.replace('{{ ACL_PORTS }}', ports_content)
    result = result.replace('{{ ACL_DESTINATIONS }}', dest_content)
    result = result.replace('{{ ACL_RULES }}', rules_content)
    
    with open(args.output, 'w') as out:
        out.write(result)
        
    print(f"Successfully rendered {args.output}")

if __name__ == "__main__":
    main()
