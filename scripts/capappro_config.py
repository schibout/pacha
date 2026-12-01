# -*- coding: utf-8 -*-
"""
Configuration commune du lanceur central et du script d'exécution.

Toutes les valeurs d'exploitation sont lues dans `config_lanceur_central.ini`.
Les connexions aux bases (hôte, utilisateur, mot de passe) sont lues dans un
second fichier, non versionné, désigné par `[fichiers] connexions`.

Seul l'emplacement du fichier .ini ne peut pas figurer dans le .ini : il est
cherché à côté de ce module, ou à l'endroit donné par la variable
d'environnement CAPAPPRO_CONFIG.
"""
import os
import sys
from configparser import ConfigParser, ExtendedInterpolation
from pathlib import Path

VARIABLE_ENV_CONFIG = "CAPAPPRO_CONFIG"
NOM_FICHIER_INI = "config_lanceur_central.ini"

_VRAI = {"oui", "yes", "true", "1", "vrai", "on"}
_FAUX = {"non", "no", "false", "0", "faux", "off", ""}


class ErreurConfiguration(Exception):
    """Clé, section ou fichier de configuration manquant ou invalide."""


class Config:
    """Accès typé au .ini, avec un message clair quand une clé manque."""

    def __init__(self, parser, fichier_principal, fichiers_lus):
        self._parser = parser
        self.fichier_principal = Path(fichier_principal)
        self.dossier = self.fichier_principal.parent
        self.fichiers_lus = list(fichiers_lus)

    def a_section(self, section):
        return self._parser.has_section(section)

    def get(self, section, cle):
        if not self._parser.has_section(section):
            raise ErreurConfiguration(
                f"Section [{section}] absente de la configuration ({self._sources()})."
            )
        if not self._parser.has_option(section, cle):
            raise ErreurConfiguration(
                f"Clé '{cle}' absente de la section [{section}] ({self._sources()})."
            )
        try:
            return self._parser.get(section, cle).strip()
        except Exception as err:
            raise ErreurConfiguration(
                f"Valeur illisible pour [{section}] {cle} : {err}"
            ) from err

    def get_int(self, section, cle):
        valeur = self.get(section, cle)
        try:
            return int(valeur)
        except ValueError as err:
            raise ErreurConfiguration(
                f"[{section}] {cle} doit être un entier (valeur lue : '{valeur}')."
            ) from err

    def get_float(self, section, cle):
        valeur = self.get(section, cle)
        try:
            return float(valeur.replace(",", "."))
        except ValueError as err:
            raise ErreurConfiguration(
                f"[{section}] {cle} doit être un nombre (valeur lue : '{valeur}')."
            ) from err

    def get_bool(self, section, cle):
        valeur = self.get(section, cle).lower()
        if valeur in _VRAI:
            return True
        if valeur in _FAUX:
            return False
        raise ErreurConfiguration(
            f"[{section}] {cle} doit valoir oui ou non (valeur lue : '{valeur}')."
        )

    def get_liste(self, section, cle, separateur=","):
        return [v.strip() for v in self.get(section, cle).split(separateur) if v.strip()]

    def get_chemin(self, section, cle):
        """Chemin absolu ; un chemin relatif est résolu depuis le dossier du .ini."""
        valeur = self.get(section, cle)
        if not valeur:
            return ""
        chemin = Path(valeur)
        if not chemin.is_absolute():
            chemin = self.dossier / chemin
        return str(chemin)

    def _sources(self):
        return ", ".join(str(f) for f in self.fichiers_lus) or "aucun fichier lu"


def chemin_config_par_defaut():
    depuis_env = os.environ.get(VARIABLE_ENV_CONFIG, "").strip()
    if depuis_env:
        return Path(depuis_env)
    return Path(__file__).resolve().parent / NOM_FICHIER_INI


def charger_config(chemin=None):
    """Lit le .ini principal puis, s'il existe, le fichier des connexions."""
    fichier = Path(chemin) if chemin else chemin_config_par_defaut()
    if not fichier.is_file():
        raise ErreurConfiguration(
            f"Fichier de configuration introuvable : {fichier}. "
            f"Placez {NOM_FICHIER_INI} à côté des scripts ou renseignez la variable "
            f"d'environnement {VARIABLE_ENV_CONFIG}."
        )
    parser = ConfigParser(interpolation=ExtendedInterpolation())
    try:
        parser.read(fichier, encoding="utf-8")
    except Exception as err:
        raise ErreurConfiguration(f"Lecture impossible de {fichier} : {err}") from err
    lus = [fichier]

    if parser.has_option("fichiers", "connexions"):
        nom = parser.get("fichiers", "connexions").strip()
        if nom:
            connexions = Path(nom)
            if not connexions.is_absolute():
                connexions = fichier.parent / connexions
            if connexions.is_file():
                try:
                    parser.read(connexions, encoding="utf-8")
                except Exception as err:
                    raise ErreurConfiguration(
                        f"Lecture impossible de {connexions} : {err}"
                    ) from err
                lus.append(connexions)
    return Config(parser, fichier, lus)


def charger_bibliotheques(cfg):
    """Importe les bibliothèques RPA internes (gdrive, gmail) depuis le dossier configuré."""
    dossier = cfg.get("chemins", "bibliotheques")
    if dossier and dossier not in sys.path:
        sys.path.append(dossier)
    try:
        from gdrive import gdrive
        from gmail import Mail
    except Exception as err:
        raise ErreurConfiguration(
            f"Import impossible des bibliothèques RPA (gdrive, gmail) depuis '{dossier}' : {err}"
        ) from err
    return gdrive, Mail


def est_vide(valeur):
    """Vrai pour None, NaN, chaîne vide ou texte 'nan' : cellule non renseignée."""
    if valeur is None:
        return True
    if isinstance(valeur, float) and valeur != valeur:
        return True
    return str(valeur).strip().lower() in ("", "nan", "none", "nat")


def formater_duree(secondes):
    """Durée HH:MM:SS, sans repasser à zéro au-delà de 24 h."""
    total = int(max(0, secondes))
    heures, reste = divmod(total, 3600)
    minutes, sec = divmod(reste, 60)
    return "%02d:%02d:%02d" % (heures, minutes, sec)
