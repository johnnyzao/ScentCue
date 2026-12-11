# Lista de pré-publicação · Scent Cue 1.0

| Entrega | Estado no pacote de materiais | Quem confirma |
| --- | --- | --- |
| Textos da ficha PT e EN | Redigidos. Limites verificáveis no teste. Conferir funcionalidades anunciadas com a build candidata | Produto |
| Categorias, classificação, Pro e países | Recomendações preparadas. Dependem das respostas, das contas e da disponibilidade comercial | Titular |
| Site de suporte e políticas | Implementado localmente em dois idiomas. Bloqueado em produção por domínio, contacto, operador, prestadores, prazos e configuração do backend | Titular e operações |
| Eliminação web | Fluxo de autenticação e pedido preparado. Confirmar com conta de teste no backend publicado e nas duas rotas | Operações |
| Google Play, imagens de destaque e ícones | Ficheiros preparados. Revisão editorial e upload por fazer | Produto |
| Capturas iPhone, iPad, Android e compra integrada | A obter na build candidata com evidência nativa por dispositivo e idioma | Release |
| Formulários Apple/Google, direitos e verificações de identidade | Matriz preparada. Faltam identidade do publicador e evidência da versão efetiva | Titular e release |
| Pagamentos, acesso de revisão e distribuição | Dependem das consolas, preços, acordos, credenciais de teste e builds assinadas | Titular e release |

## Antes de configurar

- [ ] Em `app/`, executar `python tools/audit_photos.py --release`. A cobertura atual está [incompleta](../FOTOGRAFIAS.md). Retirar imagens com origem incerta ou confirmar direitos comerciais por escrito.

- [ ] Confirma disponibilidade de «Scent Cue» no App Store Connect e identidade no Play Console. Uma pesquisa pública indexada por título não apresentou uma ficha com o mesmo nome. A disponibilidade nas consolas e a titularidade do nome continuam por confirmar. Pesquisa marcas exatas e semelhantes por território, produtos e serviços. Anota o nome público e o titular. Confirma `pt.acorde.acorde` e entrega o ID correto sem substituir um identificador já distribuído. [Pesquisa de marca no INPI](https://justica.gov.pt/registos/propriedade-industrial/marca) · [Disponibilidade de marcas na EUIPO](https://www.euipo.europa.eu/en/trade-marks/before-applying/availability)
- [ ] Confirma países de distribuição, idioma principal e localizações PT e EN nas consolas. Distingue isso do mercado português de preços.
- [ ] Verifica a conta Apple Developer e Google Play, contactos e dados fiscais e bancários. Aceita os acordos de apps pagas aplicáveis e configura o perfil de pagamentos. Confirma identidade, nome público e estatuto de comerciante da UE quando solicitado. [Comerciante UE Apple](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/) · [Conta Google Play](https://support.google.com/googleplay/android-developer/answer/10841920)
- [ ] Obtém autorização escrita para fontes de preços e condições de alertas, histórico, afiliação e uso de imagens. Confirma o alcance para Portugal continental e ilhas. Audita os créditos e os direitos dos estudos visuais. Confirma a base derivada descarregável com aviso ODbL e atribuições das fontes. [Licença ODbL](https://opendatacommons.org/licenses/odbl/1-0/)
- [ ] Aprova conteúdo final e dados do operador. Publica por HTTPS as páginas de apoio, privacidade, termos, licenças e eliminação. Valida contacto, correio de teste, download do catálogo e pedido de eliminação nas duas línguas. Preenche App Privacy, Data safety, classificação etária e público de acordo com a versão efetiva.

## Apple

- [ ] Confirma bundle ID e equipa Apple. Arquiva em macOS/Xcode, assina e verifica a versão exportada. À data do briefing, Xcode 26 ou superior, SDK iOS/iPadOS 26 ou superior, target mínimo iOS 13 ou superior. Reconcilia com o mínimo do Flutter e plugins. [Requisitos Apple em vigor](https://developer.apple.com/support/upcoming-requirements/)
- [ ] Confirma privacidade do binário, APIs de motivo obrigatório, direitos de notificações e resposta de encriptação. Verifica iPad ou corrige oficialmente a família suportada.
- [ ] Testa em TestFlight nos tamanhos alvo. Recolhe as capturas, screenshots de compra, informação de revisão, contactos e credenciais temporárias por canal autorizado.
- [ ] Configura o produto não consumível, localização e preço. Testa compra, restauração, reembolso, Pro noutra plataforma e eliminação com uma conta de teste independente. Adiciona o primeiro IAP à nova versão no App Store Connect. [Primeira compra integrada](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/)

## Google Play

- [ ] Gera AAB release com a chave de envio e Play App Signing. Confirma bibliotecas nativas compatíveis com páginas de memória de 16 KB, target API 36 ou superior para telemóveis e versão de Billing aceite na data. [Target API](https://support.google.com/googleplay/android-developer/answer/11926878) · [Páginas de 16 KB](https://developer.android.com/guide/practices/page-sizes) · [Google Play Billing](https://developer.android.com/google/play/billing/deprecation-faq)
- [ ] Configura compra única, configurações de teste, preço e reconhecimento do produto. Com a track interna, confirma o relatório de pré-lançamento, permissões e compra/restauro/reembolso com conta licenciada. Valida o Pro associado à conta em iOS.
- [ ] Preenche App access em inglês com as credenciais de revisão. Confirma a política de privacidade, a ligação específica de eliminação e Data safety. Responde a idade e público no formulário. [Revisão de acesso Google](https://support.google.com/googleplay/android-developer/answer/15748846)
- [ ] Se a conta for pessoal e criada após 13/11/2023, confirma a necessidade de 12 participantes com inscrição contínua de 14 dias no teste fechado antes de pedir produção. [Teste fechado](https://support.google.com/googleplay/android-developer/answer/14151465)

## Depois de instalar a build candidata

- [ ] Testa convidado offline, sincronização e conflitos entre contas, restauro pela loja original, acesso Pro noutra plataforma, alertas da variante correta e eliminação pela app e pela web. Regista plataforma, versão, data e resultado.
- [ ] Valida VoiceOver/TalkBack e texto ampliado nos percursos comuns. Publica apenas as declarações verificadas por plataforma. Serializa evidências sem dados de clientes.
- [ ] Seleciona release manual na Apple e publicação gerida na Google se a intenção for coordenar as duas fichas. Define gestão de falhas de email, ingestão de fontes, validação de compra e entrega de alertas. Revalida as regras das lojas na data do envio. Solicita autorização para envio e publicação depois de fechar as provas.
