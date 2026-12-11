# Scent Cue · Briefing de lançamento

11 de dezembro de 2026 · [Abrir o prompt único](PROMPT-LANCAMENTO.md) · [Estado após implementação](ESTADO-LANCAMENTO.md)

O levantamento técnico abaixo regista o ponto de partida em e77cb6e. Consulta o estado da versão para os resultados atuais.

**A pergunta que une a app é «Vale a pena usar, voltar a experimentar ou comprar?»** Um diário ajuda a escolher hoje. O que a pessoa aprendeu ao usar o perfume ajuda-a a decidir amanhã. Uma descida de preço só interessa se for do frasco certo.

## O que ficou decidido

- Para quem quer escolher o perfume do dia, organizar uma coleção a sério e descobrir ou comparar alternativas.
- iPhone e Android, com interface em português de Portugal e inglês. Preços e alertas começam em Portugal, em euros. O idioma do telefone é independente do mercado.
- Grátis com Pro desbloqueado numa compra única. **29,99 €** é o preço de referência a testar em Portugal. Uma conta opcional sincroniza dados e dá acesso ao mesmo Pro nas duas plataformas.
- Preço pago, custo por utilização, preço-alvo, ofertas reais e alertas de descida. Sem configurar lojas, contratar serviços ou submeter a app nesta fase.

## O que as pessoas tentam resolver

Pesquisa documental qualitativa. Cruzei funcionalidades anunciadas, críticas públicas e conversas em comunidades. São pistas para testar. Não houve entrevistas, teste de procura ou medição de conversão.

| Pergunta de quem usa | Evidência | Resposta proposta |
| --- | --- | --- |
| «Já experimentei este? Porque é que não o comprei?» | Há quem mantenha listas para evitar repetir amostras de que não gostou e separar o que já testou do que deseja. [r/fragrance](https://www.reddit.com/r/fragrance/comments/1qugeb2/how_do_you_actually_track_the_perfumes_you_wear/) | Ao pesquisar, ver logo «Testei · não compraria» e abrir a impressão privada. Uma amostra pode coexistir com o desejo de comprar 100 ml. |
| «Tenho 40 frascos e uso sempre os mesmos.» | Há registos em folhas de cálculo, mais de um uso por dia e procura de favoritos esquecidos. [Discussão sobre uso diário](https://www.reddit.com/r/fragrance/comments/1qugeb2/how_do_you_actually_track_the_perfumes_you_wear/) | Uma sugestão com motivo e uma ação direta «Usei hoje». Aceitar vários eventos no mesmo dia e permitir corrigir um engano. |
| «E se o meu perfume não existir aqui? E se mudar de app?» | Uma crítica pede simultaneamente registo de perfumes em falta e exportação do inventário. [Avaliações do Parfumo](https://apps.apple.com/us/app/parfumo/id1220565521?platform=iphone&see-all=reviews) | Criar a partir do próprio texto da pesquisa, associar ao catálogo mais tarde, exportar e restaurar gratuitamente. |
| «Este equivalente dura tanto na minha pele?» | Numa [conversa portuguesa sobre equivalentes](https://www.reddit.com/r/portugueses/comments/1iwa5se/perfumes_equivalentes/) a duração é um critério explícito. | Mostrar notas em comum e diferenças, com espaço para anotar duração percebida nos dois. Evitar falsa precisão. |
| «Compensa o frasco maior com portes?» | Numa [discussão em Portugal](https://www.reddit.com/r/portugal/comments/1xv95kb/andei_a_comparar_pre%C3%A7os_de_perfumes_antes_da/), os comentários levantam preço por ml e ofertas em falta. A publicação original promove um comparador. | Distinguir concentração e volume, apresentar total entregue quando conhecido, data e lojas abrangidas. Dizer «melhor oferta encontrada» dentro dessa cobertura. |

## O que aprender com a concorrência

| Referência | O que aproveitar | Limite para o Scent Cue |
| --- | --- | --- |
| [Fragrantica](https://www.fragrantica.com/search/) e [Basenotes](https://basenotes.com/newdirectory) | Descoberta por notas, filtros dentro da coleção e por estado. Do Fragrantica consultei a descrição indexada da pesquisa. | Dar acesso às notas a partir da ficha e distinguir informação em falta de uma ausência confirmada. |
| [Parfumo](https://apps.apple.com/pt/app/parfumo/id1220565521) e [PERFUMIST](https://perfumist.fr/) | Diário, coleção, inclusão e exclusão de notas, gostos e rejeições. | Começar com uma ação útil sem questionário obrigatório. Mostrar o motivo de cada sugestão. |
| [Parfumier](https://apps.apple.com/pt/app/parfumier-cole%C3%A7%C3%A3o-de-perfumes/id6823497494) | Já combina uso rápido, rotação e portabilidade. | A sugestão diária isolada é fácil de encontrar noutras apps. Ligar a experiência pessoal à escolha de uma compra em Portugal. |
| [Dupe Cabinet](https://dupecabinet.com/) | Cada associação remete para quem a afirma. | Separar comparação objetiva, opinião pessoal e alegação comercial. Nunca importar listas de terceiros sem autorização. |
| [PromoLince](https://promolince.pt/transparencia) | Explica cobertura, origem de imagens e afiliação. | Identificar lojas, critérios, atrasos e eventuais comissões. Uma oferta paga nunca terá prioridade por pagar. |

**O percurso a testar.** A Inês experimenta um EDP de 2 ml e escreve «adorei a saída, cansou-me ao fim de duas horas». Marca «voltar a testar». Na loja, ao pesquisar a marca, vê a nota antes de comprar. Se decidir avançar, escolhe 50 ml e um teto de 65 € com portes. A versão EDT de 100 ml a 49 € não dispara o alerta. Depois da compra, a amostra, a impressão e o histórico continuam acessíveis.

## O ponto de partida real

Inspeção do código e dos dados na revisão `e77cb6e`. Não foi feita uma sessão de utilização em dispositivo.

- **Catálogo.** Contei 5 379 entradas no JSON, mais duas locais, de 360 marcas. Nas importadas, 4 037 têm notas e 1 351 têm pirâmide completa. Um quarto sem notas torna frágil qualquer promessa de encontrar equivalentes para tudo. Ver [catálogo](CATALOGO.md) e [índice de pesquisa](../app/lib/src/offline_catalogue.dart).
- **Montra.** Das 5 381 fichas, 47 têm fotografia (0,87 %), das quais 24 mostram o frasco e 23 a embalagem. Há ainda três estudos visuais. Usar composição tipográfica, iniciais, ilustração assumida e notas reais para tornar as restantes distinguíveis. Medir a cobertura numa lista de perfumes procurados pelos primeiros testadores. Ver [fotografias](FOTOGRAFIAS.md).
- **Coleção.** [A persistência atual](../app/lib/src/collection_store.dart) usa uma lista em `acorde.entries.v1`, com exemplos na primeira utilização. A [biblioteca](https://pub.dev/packages/shared_preferences) desaconselha este armazenamento para dados críticos. O valor antigo `priceCents` está preservado mas oculto. Faltam operações completas de edição, eliminação, restauro e sincronização.
- **Lançamento.** [Android](../app/android/app/build.gradle.kts) ainda assina a versão de lançamento com a chave de debug. [iOS](../app/ios/Runner.xcodeproj/project.pbxproj) inclui iPad e iPhone. Ambos conservam `pt.acorde.acorde`. O ícone iOS inspecionado difere da [Curva de vidro aprovada](../identity/README.md). Verificar registos existentes antes de tocar nos identificadores. Nome, marca, domínio e disponibilidade nas lojas ficam por confirmar.

## Quanto oferecer gratuitamente

Esta divisão é uma proposta. A compra única a 29,99 € fica abaixo das opções vitalícias observadas na loja portuguesa do [Scent List, 34,99 €](https://apps.apple.com/pt/app/perfume-tracker-scent-list/id6739732515) e do [Parfumier, 59,99 €](https://apps.apple.com/pt/app/parfumier-cole%C3%A7%C3%A3o-de-perfumes/id6823497494). As ofertas diferem e estes preços não demonstram disposição para pagar.

| Grátis | Pro · compra única |
| --- | --- |
| Coleção, desejos, amostras e diário sem limite artificial. Pesquisa, notas privadas, preço pago, sugestão diária e comparação de dois perfumes. | Tiers pessoais por ocasião, rotação com critérios, comparação de três, estatísticas e custo por uso ao longo do tempo. |
| Conta e sincronização básica opcionais, exportação, restauro e eliminação. Ofertas disponíveis e um alerta ativo. | Histórico de preços autorizado, até 20 alertas ativos e regras por variante, loja e preço entregue. |

**Economia a validar.** Uma compra única financia custos recorrentes. Para 1 000 utilizadores ativos e 5 % de compradores, entram 1 499,50 € brutos uma vez. Divididos por 36 meses, equivalem a 41,65 € por mês antes de impostos, comissões, reembolsos e suporte. É uma simulação. Medir custos de sincronização, email, tarefas e dados antes de garantir limites. Consultar cada oferta uma vez por ciclo e reutilizá-la para todos os alertas elegíveis.

## O que pode bloquear as lojas

1. **Preços reais.** Investigar [Primor PT na Awin](https://ui.awin.com/merchant-profile/45793) e [Notino PT na CJ](https://www.notino.pt/programa-de-afiliados/). A [lista de feeds da Awin](https://help.awin.com/developers/docs/downloading-a-list-of-your-product-feeds) permite verificar fontes disponíveis na conta. Não há confirmação de acesso, licença de histórico, uso móvel, imagens ou notificações. Sem autorização e correspondência exata, esta parte continua pendente.
2. **Direitos.** Auditar disponibilização do JSON derivado e atribuições [ODbL](https://opendatacommons.org/licenses/odbl/1-0/), [CC BY](https://creativecommons.org/licenses/by/4.0/) e licenças de cada imagem. O [acórdão L’Oréal/Bellure](https://eur-lex.europa.eu/legal-content/PT/TXT/?uri=CELEX%3A62007CJ0487) torna especialmente delicadas listas publicitárias que apresentam produtos como imitações de marcas. Rever o uso comercial antes de associar alternativas a ofertas.
3. **Contas e compra.** Seguir as [regras Apple, em especial 3.1.3(b), 4.5.4 e 5.1.1](https://developer.apple.com/app-store/review/guidelines/), [pagamentos Google](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en) e [eliminação de conta Google](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en-GB). Testar compra, restauro, troca de plataforma e reembolso com os [eventos Apple](https://developer.apple.com/documentation/appstoreservernotifications/receiving-app-store-server-notifications) e o [ciclo Google](https://developer.android.com/google/play/billing/lifecycle/one-time). Separar a compra digital do Pro da compra física de perfumes.
4. **Privacidade e identidade.** Preparar páginas públicas, critérios de retenção e exercício de direitos segundo o [RGPD](https://eur-lex.europa.eu/eli/reg/2016/679/oj/eng/). Declarar o [estatuto de comerciante na UE](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/) e inventariar dados e SDKs para a [App Privacy](https://developer.apple.com/app-store/app-privacy-details/) e a [Data safety](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en).
5. **Apple.** À data, [Xcode 26 ou superior e SDK iOS 26 ou superior](https://developer.apple.com/support/upcoming-requirements/) para envio. Verificar [SDKs e manifestos](https://developer.apple.com/support/third-party-SDK-requirements/), [capturas por dispositivo](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/), [suporte](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/) e [primeira compra integrada com a versão](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase). É preciso [macOS e Xcode](https://docs.flutter.dev/deployment/ios) localmente ou em CI para validar o iOS.
6. **Google.** Para telemóveis, [target API 36 ou superior](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en), [páginas de 16 KB](https://developer.android.com/guide/practices/page-sizes), [Billing suportado](https://developer.android.com/google/play/billing/deprecation-faq), [recursos gráficos](https://support.google.com/googleplay/android-developer/answer/9866151) e [acesso para revisão](https://support.google.com/googleplay/android-developer/answer/15748846). Para contas pessoais criadas após 13/11/2023, planear o [teste fechado com pelo menos 12 inscritos durante 14 dias consecutivos](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en-419) antes de pedir acesso à produção. Revalidar tudo na data do envio.

## Como confirmar se a ideia funciona

Recrutar para a beta duas pessoas com poucos perfumes, duas que compram amostras e duas com coleções grandes, com ambos os sistemas representados. Pedir tarefas sem explicar a interface. Objetivos propostos, ainda sem resultados.

- Pelo menos cinco em seis conseguem guardar uma amostra ausente do catálogo e recuperar a impressão em menos de um minuto.
- Pelo menos cinco em seis registam o perfume do dia em dois toques a partir da prateleira e explicam por que apareceu a sugestão.
- Todas identificam a concentração, o volume e o total da oferta antes de ativar o alerta. Nenhum alerta de uma variante errada.
- Ao fim de sete dias, perguntar o que voltaram a usar espontaneamente e o que justificaria pagar 29,99 €. Testar recuperação de dados e do Pro entre plataformas separadamente.
