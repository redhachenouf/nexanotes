"""Cas de détection Semgrep du TP 7."""


class CurseurFictif:
    def execute(self, texte):
        return texte


def exemple(titre):
    curseur = CurseurFictif()
    return curseur.execute("SELECT * FROM notes WHERE title = '" + titre + "'")
