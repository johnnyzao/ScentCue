<p align="center">
  <img src="docs/images/scent-cue.svg" width="100%" alt="Scent Cue · Coleção de perfumes">
</p>

<p align="center">
  <strong>Projeto completo · v1.0.0</strong><br>
  Uma prateleira pessoal para escolher o perfume de hoje e recordar o que usaste.
</p>

<p align="center">
  <a href="https://github.com/johnnyzao/ScentCue/releases/download/v1.0.0/ScentCue-v1.0.0-web.zip"><strong>Descarregar a demonstração web</strong></a> &nbsp;·&nbsp;
  <a href="https://github.com/johnnyzao/ScentCue/releases/tag/v1.0.0">Release</a> &nbsp;·&nbsp;
  <a href="app/README.md">Guia da app</a>
</p>

<p align="center">
  <a href="docs/release/web-review/pt-PT-inicio.png"><img src="docs/release/web-review/pt-PT-inicio.png" width="31%" alt="Início em português com Coco Mademoiselle e cinco notas para explorar"></a>
  <a href="docs/release/web-review/en-today.png"><img src="docs/release/web-review/en-today.png" width="31%" alt="Prateleira em inglês no modo Noite, com a sugestão de hoje"></a>
  <a href="docs/release/web-review/pt-PT-diario.png"><img src="docs/release/web-review/pt-PT-diario.png" width="31%" alt="Diário com um uso assinalado no calendário"></a>
</p>

<p align="center"><sub>Capturas reais da versão web, com uma coleção de demonstração. Português de Portugal e inglês, em modo Dia ou Noite.</sub></p>

## 🌿 Da primeira amostra ao diário

Imagina que tens uma amostra de 1,75 ml e queres decidir se vale a pena comprar o frasco. Guarda o perfume na **Prateleira**, aponta o preço e escreve a tua primeira impressão. Sempre que o usares, toca em **Usei hoje**. O **Diário** ajuda-te a perceber a que perfumes voltas.

Para encontrar algo novo, toca numa nota como *bergamota* e combina-a com outras que queres incluir ou evitar. Podes pesquisar **5 381 edições de 360 marcas** sem ligação à rede e guardar as próximas experiências em **Desejos**.

## 🧴 Experimentar

Descomprime o [ZIP da demonstração](https://github.com/johnnyzao/ScentCue/releases/download/v1.0.0/ScentCue-v1.0.0-web.zip). Na pasta que contém `index.html`, inicia um servidor local com Python 3.

```sh
python -m http.server 8795 --bind 127.0.0.1
```

Abre [o Scent Cue](http://127.0.0.1:8795/) no Chrome. A coleção começa vazia e fica guardada nesse navegador. Em **Definições** podes experimentar exemplos ou exportar uma cópia JSON.

- [Movimento do menu](http://127.0.0.1:8795/?motion=menu) · escolhe outro separador e usa a linha do tempo para rever a transição.
- [Montra de 360°](http://127.0.0.1:8795/?perfume=armaf&motion=1) · arrasta o estudo 3D do Armaf para o rodar e percorre as notas olfativas.

<details>
<summary><strong>Executar o código Flutter e correr os testes</strong></summary>

Com Git, Flutter 3.50.1, Dart 3.14 e Chrome instalados, executa estes comandos a partir da pasta onde queres clonar o projeto.

```sh
git clone --branch v1.0.0 https://github.com/johnnyzao/ScentCue.git
cd ScentCue/app
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

O último comando abre a app no Chrome. O modo local funciona sem conta nem chaves. A [configuração técnica](app/README.md) cobre Android, iOS e a compilação web com os controlos de movimento.

</details>

## 📦 O que ficou na versão final

O desenvolvimento terminou na **v1.0.0**. Esta release preserva o código e a demonstração local. A app não chegou à App Store nem ao Google Play. A sincronização, as compras Pro, os preços de lojas e as notificações dependem de serviços externos que ficam desligados por omissão.

| Área | Onde explorar |
| --- | --- |
| Aplicação | [Flutter](app/lib/) · [Testes](app/test/) · [Galeria de capturas](docs/release/web-review/) |
| Produto | [Pesquisa](docs/BRIEFING-LANCAMENTO.md) · [Prompt de implementação](docs/PROMPT-LANCAMENTO.md) · [Estado final](docs/ESTADO-LANCAMENTO.md) |
| Identidade | [Estudos visuais](identity/README.md) · [Teaser «Fica no ar»](https://github.com/johnnyzao/ScentCue/releases/download/v1.0.0/scent-cue-fica-no-ar.mp4) |
| Serviços | [Supabase](supabase/) · [Guia de configuração](docs/release/BACKEND.md) · [Materiais das lojas](docs/release/README.md) |

## Créditos e cobertura

O [catálogo](docs/CATALOGO.md) combina dados do Scento e do Openfume. Consulta o [aviso de atribuição e licenças](app/assets/catalogue/NOTICE.txt). A seleção inclui **24 fotografias de frascos e 23 de embalagens**. As outras edições continuam pesquisáveis. As [48 candidatas em revisão](docs/FOTOGRAFIAS.md) conservam os créditos e as fontes, sem os ficheiros de imagem.

As capturas mostram fotografias de Brownchl, Gonna Fly Now, Bruce The Deus e Jacek Halicki, com recortes sobre cenários próprios. O [manifesto fotográfico](app/assets/catalogue/photos.json) identifica a origem e a licença de cada imagem. [Newsreader e Manrope](app/assets/fonts/) incluem as respetivas licenças OFL.
