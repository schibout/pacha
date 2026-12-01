# -*- coding: utf-8 -*-
"""
Lanceur central : lit l'ordonnanceur (Google Sheet) et lance, pour chaque
projet actif, le script d'exécution générique.

Created on Tue Dec  5 12:08:13 2023
@author: jguedes
V2.0 - configuration entièrement externalisée (config_lanceur_central.ini),
       lancement sans shell, délai maximal et parallélisme réglables.

Sans paramètre : tous les projets à "oui".
Avec la variable d'environnement définie par [ordonnanceur] variable_env_id_exec
(RD_OPTION_IDEXEC sous Rundeck) : uniquement les IdExec listés, séparés par des virgules.
"""
import os
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

from capappro_config import (
    ErreurConfiguration,
    charger_bibliotheques,
    charger_config,
    est_vide,
    formater_duree,
)


def lire_ids_demandes(texte):
    """'12, 37' -> [12, 37] ; vide ou absent -> None (tous les projets actifs)."""
    if texte is None or not str(texte).strip():
        return None
    try:
        return [int(morceau.strip()) for morceau in str(texte).split(",") if morceau.strip()]
    except ValueError as err:
        raise ValueError(f"Identifiants d'exécution invalides : '{texte}'") from err


def selectionner_projets(df, cfg, ids=None):
    """
    Retourne (projets à lancer, messages d'erreur).
    Un projet est un dictionnaire des paramètres attendus par le script d'exécution.
    """
    o = "ordonnanceur"
    col = {
        cle: cfg.get(o, "col_" + cle)
        for cle in ("id_exec", "projet", "execution", "drive_entree", "drive_sortie",
                    "dataviz", "lanceur", "diffusion", "expiration", "config")
    }
    dataviz_actif = cfg.get_bool("dataviz", "actif")
    valeur_oui = cfg.get(o, "valeur_execution").lower()

    actifs = df.loc[df[col["execution"]].astype(str).str.lower() == valeur_oui]
    projets, erreurs = [], []
    for _, ligne in actifs.iterrows():
        try:
            id_exec = int(float(ligne[col["id_exec"]]))
        except (TypeError, ValueError):
            erreurs.append(
                f"Ligne ignorée : {col['id_exec']} non numérique "
                f"('{ligne[col['id_exec']]}') pour le projet '{ligne[col['projet']]}'."
            )
            continue
        if ids is not None and id_exec not in ids:
            continue

        def valeur(cle, ligne=ligne):
            v = ligne.get(col[cle])
            return None if est_vide(v) else str(v).strip()

        projet = {
            "idExec": str(id_exec),
            "ProjectName": valeur("projet"),
            "DownloadDossier_drive_id": valeur("drive_entree"),
            "filenameLanceur": valeur("lanceur"),
            "UploadDossier_drive_id": valeur("drive_sortie"),
            "ListeDeDiffusion": valeur("diffusion"),
            "requestExpirationDate": valeur("expiration"),
            "configBDD": valeur("config"),
            "copiedataviz": valeur("dataviz"),
        }
        obligatoires = ("ProjectName", "DownloadDossier_drive_id", "filenameLanceur", "configBDD")
        manquants = [cle for cle in obligatoires if not projet[cle]]
        if manquants:
            erreurs.append(
                f"Projet {id_exec} ({projet['ProjectName']}) non lancé : "
                f"données obligatoires manquantes ({', '.join(manquants)})."
            )
            continue
        destination_dataviz = dataviz_actif and projet["copiedataviz"]
        if not projet["UploadDossier_drive_id"] and not destination_dataviz:
            erreurs.append(
                f"Projet {id_exec} ({projet['ProjectName']}) non lancé : aucune destination "
                "(dossier Drive de sortie vide et copie DataViz absente ou désactivée)."
            )
            continue
        projets.append(projet)
    return projets, erreurs


def construire_commande(cfg, projet):
    """Commande sous forme de liste : aucun passage par le shell, aucune injection possible."""
    python = cfg.get("chemins", "interpreteur_python") or sys.executable
    commande = [python, cfg.get_chemin("chemins", "script_execution")]
    for cle, valeur in projet.items():
        if valeur:
            commande.append(f"--{cle}={valeur}")
    commande.append(f"--config={cfg.fichier_principal}")
    return commande


def lancer_projet(cfg, projet, executer=subprocess.run):
    """Lance un projet et retourne un dictionnaire : code retour, sorties, durée."""
    commande = construire_commande(cfg, projet)
    encodage = cfg.get("execution", "encodage_sortie_processus")
    duree_max = cfg.get_int("execution", "timeout_projet_secondes") or None
    env = dict(os.environ)
    env["PYTHONIOENCODING"] = encodage + ":replace"
    debut = time.time()
    res = {"projet": projet, "code": None, "sortie": "", "erreur": "", "duree": ""}
    try:
        processus = executer(
            commande, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env, timeout=duree_max
        )
        res["code"] = processus.returncode
        res["sortie"] = (processus.stdout or b"").decode(encodage, errors="replace")
        res["erreur"] = (processus.stderr or b"").decode(encodage, errors="replace")
    except subprocess.TimeoutExpired:
        res["erreur"] = f"Durée maximale dépassée ({duree_max} s) : le traitement a été arrêté."
    except Exception as err:
        res["erreur"] = f"Erreur dans le lancement de la commande : {err}"
    res["duree"] = formater_duree(time.time() - debut)
    return res


def main(bibliotheques=None, executer=subprocess.run, chemin_config=None):
    try:
        cfg = charger_config(chemin_config)
        gdrive_cls, mail_cls = bibliotheques or charger_bibliotheques(cfg)
        o = "ordonnanceur"
        nom_robot = cfg.get("mail", "nom_robot_central")
        variable = cfg.get(o, "variable_env_id_exec")
        parallele = max(1, cfg.get_int("execution", "projets_paralleles"))
        ids = lire_ids_demandes(os.environ.get(variable))
    except (ErreurConfiguration, ValueError) as err:
        print("ERREUR DE CONFIGURATION :", err, file=sys.stderr)
        return 2

    print(f"Environnement : {cfg.get('env', 'environnement')} - configuration : {cfg.fichier_principal}")
    print("Exécutions demandées :", "tous les projets actifs" if ids is None else ids)

    mail = mail_cls()
    erreurs = []
    projets = []
    try:
        drive = gdrive_cls(cfg.get(o, "dossier_drive_id"), token=cfg.get(o, "jeton"))
        df = drive.exportGsheetToDataFrame(cfg.get(o, "spreadsheet_id"), cfg.get(o, "onglet_projets"))
        projets, erreurs = selectionner_projets(df, cfg, ids)
    except Exception as err:
        erreurs.append(f"Lecture de l'ordonnanceur central impossible : {err}")

    if ids is not None:
        trouves = {int(p["idExec"]) for p in projets}
        absents = [i for i in ids if i not in trouves]
        if absents:
            print("Identifiants demandés non lancés (absents, inactifs ou incomplets) :", absents)

    print(f"{len(projets)} projet(s) à lancer, {parallele} en parallèle.")

    def traiter(projet):
        print(f"Lancement du projet {projet['idExec']} - {projet['ProjectName']}")
        return lancer_projet(cfg, projet, executer)

    if parallele == 1:
        resultats = (traiter(p) for p in projets)
    else:
        pool = ThreadPoolExecutor(max_workers=parallele)
        resultats = pool.map(traiter, projets)

    for res in resultats:
        projet = res["projet"]
        titre = f"{projet['idExec']} - {projet['ProjectName']}"
        print("=" * 100, f"\nPROJET {titre} : code retour {res['code']} en {res['duree']}\n", "=" * 100)
        print(res["sortie"])
        if res["code"] == 0:
            print("Le traitement de la commande s'est bien déroulé.")
        else:
            print("Le traitement de la commande a rencontré une erreur.\n", res["erreur"])
            erreurs.append(f"Projet {titre} en erreur (code retour {res['code']}).\n{res['erreur']}")

    if erreurs:
        message = "\n\n".join(erreurs)
        print("Envoi d'un mail d'incident :\n", message)
        try:
            mail.ErreurRobot(
                nomRobot=nom_robot,
                subjectMail=cfg.get("mail", "objet_incident_central").format(robot=nom_robot),
                msgTo=cfg.get("mail", "destinataire_incident_central"),
                msgError=message,
            )
        except Exception as err:
            print("Envoi du mail d'incident impossible :", err, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
