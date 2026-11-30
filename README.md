# Carwash

**Qualidade e Brilho Impecável para o seu Veículo**

Site e aplicativo Android (PWA) para agendar lavagem de carros e motos nas unidades FMU de São Paulo.
Trabalho escolar feito com HTML, CSS e JavaScript puro: sem frameworks, sem servidor próprio e sem custo.

## Ver o site

- **Site (GitHub Pages):** https://labdogui.github.io/Carwash-Alpha/
- **Código-fonte comentado:** https://labdogui.github.io/Carwash-Alpha/codigo-fonte.html (também há um link no rodapé da tela de login).
- **Cópia alternativa (Netlify):** https://rococo-licorice-04fdcc.netlify.app
- **Apresentação com todas as telas:** [docs/Carwash_Prototipo_Site_e_App.pdf](docs/Carwash_Prototipo_Site_e_App.pdf)

### Instalar no Android

Abra o site no Chrome do celular, toque nos três pontinhos e escolha **Instalar app** (ou **Adicionar à tela inicial**). Depois de aberto uma vez, o app funciona também sem internet, exceto mapa, fotos e tour 360°.

### Rodar no computador

Não precisa instalar nada. Baixe o repositório e abra o `index.html` no navegador. Para testar o app instalável (service worker), sirva a pasta por um servidor local, por exemplo `python3 -m http.server 8000` e abra http://localhost:8000.

## O que o app faz

| Área | Funções |
|---|---|
| Cliente | Cadastro com nome social e aceite das regras de uso, veículos com placa Mercosul, agendamento (serviço, unidade no mapa ou na lista, dia e horário), "Nossas unidades" com mapa, fotos da região, tour 360° e "Como chegar", preferência de colaborador, pagamento por Pix ou no local, comprovante em PDF, "Meus agendamentos" com status ao vivo, cancelar, reagendar, estorno, reclamação e Fale conosco |
| Colaborador | Entra escolhendo o nome, busca a lavagem pelo código e atualiza o andamento (Iniciando, Em Lavagem, Com Problema, Concluído) |
| Administrador | Indicadores do dia, pátio em tempo real, agendamentos, clientes, colaboradores, solicitações, lucros e agendamentos por unidade, problemas por mês e por unidade, formas de pagamento e exportação para Excel (.xlsx) |

## Tecnologias e arquitetura

| Item | O que usamos |
|---|---|
| Linguagens | HTML5, CSS3 e JavaScript puro (sem frameworks, sem build) |
| Tipo de app | SPA + PWA instalável no Android, com modo offline (service worker); e app Flutter em `flutter_app/` |
| Banco de dados (hoje) | `localStorage` do navegador: os dados ficam no aparelho |
| Banco de dados (nuvem) | Supabase (PostgreSQL gratuito), **opcional**: o código está pronto e liga ao preencher as chaves em `js/config.js` |
| Servidor próprio | Não há: as regras rodam no navegador |
| Hospedagem | GitHub Pages (e cópia no Netlify) |
| Mapas e tour | Leaflet + OpenStreetMap, Pannellum e Street View |

Detalhes em [docs/ARQUITETURA.md](docs/ARQUITETURA.md) e [docs/BANCO-DE-DADOS.md](docs/BANCO-DE-DADOS.md). O esquema SQL proposto para o Supabase está em [docs/banco-de-dados.sql](docs/banco-de-dados.sql).

## App Flutter

Além do site (PWA), existe uma versão em **Flutter** na pasta [`flutter_app/`](flutter_app/), que usa o **mesmo banco Supabase** do site: o que o cliente agenda no app aparece no painel do admin do site, e vice-versa. Veja o que já tem, como rodar e como gerar o APK em [flutter_app/README.md](flutter_app/README.md). O APK é gerado pelo GitHub (aba Actions → Artifacts).

## Senhas de demonstração

| Acesso | Senha |
|---|---|
| Administrador | `Admin@2026` |
| Colaboradores | nome + `@2026` (ex.: `Eziel@2026`, `Guilherme@2026`, `Murilo@2026`, `Eduarda@2026`, `Lucas@2026`) |

No painel admin, o botão "Carregar dados de demonstração" preenche o sistema com clientes e agendamentos de exemplo.

## Estrutura

```
index.html            estrutura da página (carrega o CSS e os scripts)
codigo-fonte.html     mapa do código, com visualizador de cada arquivo
manifest.webmanifest  app instalável no Android
sw.js                 service worker (funciona sem internet)
css/estilo.css        todo o visual (modo claro e escuro)
js/                   programação, um arquivo por assunto
  config.js           serviços, preços, unidades (endereço, mapa, fotos, 360°), horários, colaboradores, senhas e chave Pix
  banco-local.js      dados guardados no navegador (localStorage)
  banco-supabase.js   banco na nuvem (Supabase), opcional: login e sincronização
  regras-de-negocio.js, telas-cliente.js, tela-colaborador.js,
  telas-unidades.js   escolha do local, "Nossas unidades" e página de cada unidade
  mapa-e-tour360.js   mapa (Leaflet + OpenStreetMap) e tour 360° (Pannellum)
  painel-admin.js, painel-admin-telas.js, exportar-excel.js,
  pix.js, comprovante-pdf.js, eventos.js, navegacao.js, app.js ...
img/ icons/ logo/     logotipo e ícones
docs/                 apresentação em PDF, arquitetura e banco de dados
LEIA-ME.txt           explicação completa da estrutura
```

## Observações

- Por padrão, os dados ficam no navegador de cada aparelho (localStorage). Para compartilhar entre celulares, ligue o Supabase seguindo [docs/BANCO-DE-DADOS.md](docs/BANCO-DE-DADOS.md).
- O Pix está em modo demonstração (chave fictícia). Para usar uma chave real, edite `PIX_KEY`, `PIX_NAME` e `PIX_CITY` em `js/config.js`.
- **Unidades:** endereço, posição no mapa, fotos e foto 360° de cada unidade ficam em `UNIT_INFO`, em `js/config.js`. Sem fotos próprias, o app mostra fotos de lugares conhecidos perto da unidade (Wikipédia/Wikimedia Commons); sem foto 360°, o tour usa o Google Street View do endereço. O mapa, as fotos e o tour precisam de internet; sem conexão, o app mostra um aviso e o resto continua funcionando.
- O QR Code usa a biblioteca de código aberto de Kazuhiko Arase (licença MIT). O mapa usa a biblioteca Leaflet com o mapa público do OpenStreetMap, e o tour 360° usa o Pannellum; as duas são carregadas da internet só quando a tela de locais abre. Todo o resto foi escrito para o projeto.
