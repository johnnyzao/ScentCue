# Scent Cue · Fichas e materiais das lojas

Materiais preparados para revisão. Confirma o que funciona na build candidata antes de copiar a ficha ou ativar o Pro. Ajusta textos, capturas e formulários ao comportamento efetivo da versão enviada.

## Textos e configuração

- [Textos PT e EN](store-text.json) para nome, subtítulo, texto promocional, palavras-chave, descrições, notas Google e Pro. Na App Store, usa Português (Portugal) e a variante de inglês decidida na conta. Não há campo «Novidades» na primeira versão. [Campos da versão na App Store](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/) · [Informação da app](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/) · [Ficha Google Play](https://support.google.com/googleplay/android-developer/answer/9859152)
- Categoria proposta nas duas lojas **Estilo de vida / Lifestyle**. Classificação indicativa Apple **4+**, sujeita ao questionário vigente e ao comportamento dos links externos. No Google, deixa a classificação à IARC após o questionário. Define separadamente o público previsto, responde sobre compras, ligações e conteúdo real. A app foi concebida para entusiastas de perfumaria. [Idades Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/) · [Classificações Google Play](https://support.google.com/googleplay/android-developer/answer/9859655)
- **Scent Cue Pro** é não consumível na Apple e produto de compra única sem consumo na Google. Alinha o ID com a app e o servidor antes de criar o produto. A referência em Portugal é 29,99 €. Mostra o preço localizado devolvido pela loja. Deixa múltiplas quantidades desativadas. Na Apple, deixa partilha familiar desligada até validar suporte. A primeira compra Apple segue com a nova versão da app. [Metadados de compra Apple](https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information/) · [Submissão do primeiro produto](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/) · [Compra única Google](https://support.google.com/googleplay/android-developer/answer/1153481)
- [Guião de revisão em inglês](REVIEW-EN.md) para percursos, credenciais e provas. [Matriz de dados](DATA-DISCLOSURES.md) para responder aos formulários com a build final. [Lista de pré-publicação](CHECKLIST.md) para bloqueios, responsáveis e validação.

## Recursos gráficos

| Uso | Ficheiro | Formato |
| --- | --- | --- |
| App icon Google Play | [google-icon.png](assets/google-icon.png) | PNG RGBA 512 × 512 |
| Ícone do produto Pro Google Play | [google-pro-icon.png](assets/google-pro-icon.png) | PNG RGBA 512 × 512 |
| Feature graphic PT | [google-feature-pt-PT.png](assets/google-feature-pt-PT.png) | PNG RGB 1024 × 500 |
| Feature graphic EN | [google-feature-en.png](assets/google-feature-en.png) | PNG RGB 1024 × 500 |

As imagens de destaque usam as representações de bergamota, cedro e baunilha já produzidas para o catálogo. As áreas de texto e fundo usam Newsreader e Aço e ardósia. Descrição de imagem sugerida em PT «Bergamota, cedro e baunilha ao lado do título A tua coleção de perfumes». Em EN «Bergamot, cedar and vanilla beside the title Your fragrance collection». [Especificações e textos alternativos Google](https://support.google.com/googleplay/android-developer/answer/9866151)

Para regenerar, executa `node docs/release/build_store_assets.cjs` com Playwright, Chrome e Python/Pillow. Se o Playwright estiver instalado noutro projeto, define `SCENT_CUE_PLAYWRIGHT` com a pasta do módulo. Usa o mesmo comando com `--native` para regenerar os ícones, marcas de arranque e favicon da app.

### Referências de revisão web

[Início PT](web-review/pt-PT-inicio.png) · [Hoje PT](web-review/pt-PT-hoje.png) · [Diário PT](web-review/pt-PT-diario.png) · [Start EN](web-review/en-start.png) · [Today EN](web-review/en-today.png) · [Diary EN](web-review/en-diary.png)

Capturas do Flutter Web em Chrome com uma coleção de teste descartável. Reservadas à revisão interna. Os valores do exemplo foram introduzidos pelo teste local.

### Capturas a obter na build candidata

| Ordem | PT | EN | Ecrã a captar |
| --- | --- | --- | --- |
| 1 | Escolhe hoje | Pick today’s scent | Prateleira com sugestão e motivo |
| 2 | Recorda o que testaste | Remember what you sampled | Impressão pessoal de uma amostra |
| 3 | Compara perfumes | Compare fragrances | Comparador gratuito com duas versões |
| 4 | Acompanha o preço | Follow the price | Oferta real para Portugal, stock e portes, sem contas pessoais |
| 5 | Revê a tua coleção | Revisit your collection | Prateleira ou diário. Marcar «Pro» se for uma análise paga |
| Revisão do produto | Scent Cue Pro | Scent Cue Pro | Ecrã que mostra as vantagens e o preço vindo da loja de teste |

Aguarda prova nativa por dispositivo e idioma antes de carregar. Capturas de revisão web podem ajudar internamente. A Apple pede um conjunto compatível com iPhone e, se suportado, iPad de 13 pol. Confirma as dimensões que a consola pede e exporta sem transparência. No Google, carrega 2 a 8 capturas de telefone e as de dispositivos adicionais que a build suporta. Usa imagens da build efetiva, com dados de demonstração e sem segredos. [Capturas Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) · [Capturas Google](https://support.google.com/googleplay/android-developer/answer/9866151)

## Páginas públicas

O site estático bilingue encontra-se em [public/](../../public/index.html). Podes pré-visualizar localmente com `python -m http.server 8796 --directory public --bind 127.0.0.1`. Não exponhas o servidor de desenvolvimento na internet.

| Destino | PT | EN |
| --- | --- | --- |
| Suporte | `pt-PT/suporte.html` | `en/support.html` |
| Privacidade | `pt-PT/privacidade.html` | `en/privacy.html` |
| Termos | `pt-PT/termos.html` | `en/terms.html` |
| Licenças | `pt-PT/licencas.html` | `en/licenses.html` |
| Eliminação web | `pt-PT/eliminar-conta.html` | `en/delete-account.html` |

Para preparar um diretório de publicação, preenche a configuração a partir do [exemplo](site-config.example.json) com valores verificados, fora do repositório, e executa `python docs/release/build_public.py --config CAMINHO_CONFIG --output CAMINHO_SAIDA`. Sem configuração, o script gera o site de revisão com aviso, contactos ausentes e eliminação web desligada. O build de produção exige responsável, morada, email, data, prestadores e prazos confirmados nos dois idiomas. Atualiza o texto se o comportamento ou os fluxos de dados diferirem. A configuração contém uma chave **publicável** Supabase. Credenciais administrativas ficam no servidor.

Configura HTTPS, páginas sem login e MIME corretos. Serve `data/catalogue.json.gz` como ficheiro gzip descarregável. Não definas `Content-Encoding: gzip` nesse ficheiro. O build inclui um instantâneo comprimido da base ODbL da app, aviso de atribuição, manifesto de fotografias e licenças de fonte. Publica os caminhos indicados no domínio real. Testa-os a partir da app e sem sessão.

A página de eliminação autentica por email e palavra-passe junto do Supabase. Após confirmação chama a função `delete-account` com o JWT e `{"confirmation":"delete"}`. O site interpreta a eliminação como concluída após `200 {"deleted":true}`. O site não guarda tokens ou palavras-passe em cookies ou no armazenamento do browser. Verifica CORS com o domínio publicado, o texto de retenção e o caso de uma conta que perdeu o acesso.

## Email

Modelos Supabase [confirmação](email/confirm-signup.html) e [recuperação](email/recovery.html). Assuntos de fallback bilingue sugeridos:

- Scent Cue · Confirma o email / Verify your email
- Scent Cue · Recuperar acesso / Reset your password

O corpo usa o metadado `locale` com `pt-PT` ou `en`, com inglês na ausência. Na confirmação usa `.ConfirmationURL` com os destinos autorizados. A recuperação usa `.Token` introduzido na app e verificado como OTP de recuperação. Configura SMTP, domínio e remetente reais. Desativa a reescrita e rastreio de ligações. Testa a entrega e os redirects nos dois sistemas, incluindo links usados ou expirados e scanners de email. Se a infraestrutura consumir links ao pré-abri-los, usa a opção com confirmação explícita ou código documentada pela Supabase. [Modelos de email e limites](https://supabase.com/docs/guides/auth/auth-email-templates)

## Validação local

`node docs/release/verify_materials.cjs` verifica os limites dos textos, os formatos e dimensões dos quatro recursos gráficos, a paridade entre downloads e catálogo da app e as doze páginas em Chrome. Testa a navegação entre idiomas, conteúdo sem transbordo a 320 px, formulário bloqueado na versão de revisão e pedido configurado com credenciais inválidas, falha temporária e sucesso simulados. A validação de produção precisa do domínio e do backend reais com contas descartáveis.

Os recursos Android passaram compilação e ligação isoladas com AAPT2 e API 36. Os PNGs referenciados no asset catalog iOS foram inspecionados por dimensão e transparência, incluindo a imagem de loja de 1024 px sem alfa e as seis variantes de arranque. No iOS falta compilar o storyboard com Xcode e abrir o ecrã num dispositivo. No Android falta observar o arranque e as máscaras de ícone em dispositivos. [Arranque Android](https://developer.android.com/develop/ui/views/launch/splash-screen) · [Arranque iOS](https://developer.apple.com/documentation/xcode/specifying-your-apps-launch-screen/)
