# Scent Cue — Fica no ar.

Segundo ensaio da skill `/motion-teaser`, independente do BitBuddies e sem integração na app Scent Cue. Estudo de marca de 12 segundos, 16:9, 30 fps e sem som. «Fica no ar.» pertence a este estudo, não à identidade oficial.

- `index.html` contém o palco SVG, o lettering desenhado e os controlos da prévia. Abre diretamente em Chrome.
- `scene.js` define os tempos, a passagem do logótipo para o traço e o leitor. `scene.css` define a escala e a tipografia.
- `assets/` inclui cópias inalteradas dos símbolos Curva de vidro 03B Dia/Noite e das fontes Newsreader e Manrope, com as licenças de fonte. Origem na pasta `scent-cue/identity/assets/brand/`. A marca mantém o descritor «Your perfume collection».

[Filme MP4](https://github.com/johnnyzao/ScentCue/releases/download/v1.0.0/scent-cue-fica-no-ar.mp4) · [Fontes do estudo](https://github.com/johnnyzao/ScentCue/releases/download/v1.0.0/scent-cue-fonte.zip)

## Tempos e mecanismo

| Tempo | Ação |
| --- | --- |
| 0–2,45 s | A marca apresenta-se sobre ardósia. |
| 2,45–3,92 s | A linha nasce no ponto (39, 58) do SVG oficial, contorna o espaço e entrega a ponta no primeiro ponto do F. O papel abre a partir da mesma zona. |
| 3,92–9,09 s | Percursos SVG escritos por ordem. O traço manteve um ponto contínuo na passagem para a primeira letra. |
| 9,64–12 s | A frase e a pequena assinatura Scent Cue ficam fixas para leitura. |

A referência do TikTok não abriu neste ensaio. O mecanismo de continuidade é uma adaptação original do princípio testado na demo anterior do Quinas, não uma reprodução do vídeo de referência.

## Reexportar

Num ambiente Python com `playwright`, `imageio-ffmpeg`, `av`, `numpy` e Chrome, executar a partir desta pasta com os scripts instalados de `motion-design-docs`. Usar um novo nome para preservar a revisão entregue.

```powershell
$motionScripts = Join-Path $env:USERPROFILE '.claude/skills/motion-design-docs/scripts'
python -B "$motionScripts/render_scene.py" index.html scent-cue-fica-no-ar-v2.mp4 --width 1920
python -B "$motionScripts/verify_render.py" scent-cue-fica-no-ar-v2.mp4
```
