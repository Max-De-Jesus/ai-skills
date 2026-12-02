# ai-skills

Dépôt public centralisant les **skills** d'agents IA (`Max-De-Jesus`) pour tous les postes (Windows, Linux / Kali) et futurs PC.

## Contenu

- `skills/` : ensemble des skills (`SKILL.md`, scripts, ressources et références).
- `install.ps1` : script d'installation / mise à jour sous Windows (PowerShell).
- `install.sh` : script d'installation / mise à jour sous Linux / macOS.

## Installation sur un nouveau PC

### Windows (PowerShell)
```powershell
git clone https://github.com/Max-De-Jesus/ai-skills.git "$HOME\repos\ai-skills"
pwsh -File "$HOME\repos\ai-skills\install.ps1"
```

### Linux / Kali (Bash)
```bash
git clone https://github.com/Max-De-Jesus/ai-skills.git "$HOME/repos/ai-skills"
bash "$HOME/repos/ai-skills/install.sh"
```

## Mettre à jour un PC existant

```bash
cd ~/repos/ai-skills && git pull --ff-only
```
Puis relancer `install.ps1` (Windows) ou `install.sh` (Linux).

## Règle de sécurité

Aucun secret réel (`.env`, clé API, jeton, certificat) ni donnée personnelle ne doit jamais être ajouté dans ce dépôt public.
