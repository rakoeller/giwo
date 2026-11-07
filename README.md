# GiWo Flyer und Plakat

Dieses Repository enthält die LaTeX-Quellen und die erzeugten PDFs für den GiWo 2027. Der Flyer ist zweiseitig im A4-Querformat angelegt, das Plakat im A3-Hochformat.

## Voraussetzungen

Installiere MacTeX oder TeX Live mit `pdflatex`, `latexmk`, Source Sans Pro und `wasysym`.

## PDFs erzeugen

Im Quellenordner `GiWo_Flyer_LaTeX/quellen`:

```sh
latexmk -pdf -g -interaction=nonstopmode -file-line-error -halt-on-error -outdir=../pdf flyer.tex
latexmk -pdf -g -interaction=nonstopmode -file-line-error -halt-on-error -outdir=../pdf plakat.tex
```

Die PDFs werden in `GiWo_Flyer_LaTeX/pdf/` abgelegt. In VS Code stehen die Tasks **LaTeX: Flyer**, **LaTeX: Plakat**, **LaTeX: Flyer und Plakat** und **Druckbilder exportieren** zur Verfügung. Der Druckbild-Task baut beide PDFs und exportiert anschließend die PNGs.

## Druckbilder erzeugen

Der Task **Druckbilder exportieren** baut zuerst beide PDFs und exportiert dann drei einzelne PNGs nach `GiWo_Flyer_LaTeX/druckbilder/`: Flyer-Außenseite, Flyer-Innenseite und Plakat. Die Bilder werden mit 300 dpi, 3 mm Beschnitt und Schnittmarken ausgegeben. Der Exporter verwendet Swift und die auf macOS vorhandenen PDFKit/Core Image Frameworks.

## Inhalte anpassen

Datum, Ort und Preise stehen am Anfang von `GiWo_Flyer_LaTeX/quellen/flyer.tex` beziehungsweise `plakat.tex`. Die Workshop-Schalter (`WorkshopAnfaenger`, `WorkshopFortgeschritten` usw.) steuern, welche Angebote erscheinen.

## Grafiken

- Grafiken und Logoquellen liegen in `GiWo_Flyer_LaTeX/grafiken/`.
- LaTeX-Quellen liegen in `GiWo_Flyer_LaTeX/quellen/`.
- PDFs liegen in `GiWo_Flyer_LaTeX/pdf/`.
- Druckbilder liegen in `GiWo_Flyer_LaTeX/druckbilder/`.
- Das Export-Skript liegt in `GiWo_Flyer_LaTeX/tools/`.

Die `.gitignore` am Repository-Root schließt LaTeX-Zwischendateien und macOS-`.DS_Store`-Dateien aus.