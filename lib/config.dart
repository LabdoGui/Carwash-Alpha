// Carwash — lib/config.dart
// CONFIGURAÇÕES: serviços e preços, unidades FMU (endereço, mapa, fotos e tour 360°), horários, colaboradores,
// senhas, e-mail de contato, banco na nuvem (Supabase) e a CHAVE PIX.

/// Um serviço da tabela de preços.
class Servico {
  final String id, grp, name, desc;
  final double price;

  /// Se preenchido, o serviço só aparece para essa categoria ('Carro' ou 'Moto').
  final String? only;
  const Servico({required this.id, required this.grp, required this.name, required this.price, required this.desc, this.only});
}

/* ============ dados ============ */
const List<Servico> servicos = [
  Servico(id: 'express', grp: 'Lavagens', name: 'Lavagem Externa Rápida', price: 80, desc: 'Lavagem externa rápida com secagem'),
  Servico(id: 'ecologica', grp: 'Lavagens', name: 'Lavagem Ecológica (a seco)', price: 100, desc: 'Limpeza a seco, sem uso de água'),
  Servico(id: 'ducha', grp: 'Lavagens', name: 'Ducha Proteção', price: 120, desc: 'Lavagem externa com ducha de proteção'),
  Servico(id: 'simples', grp: 'Lavagens', name: 'Simples c/ Cera', price: 170, desc: 'Lavagem externa com aplicação de cera'),
  Servico(id: 'completa', grp: 'Lavagens', name: 'Completa c/ Cera', price: 220, desc: 'Lavagem externa e interna com cera'),
  Servico(
    id: 'motor',
    grp: 'Estética e cuidados',
    name: 'Lavagem de Motor',
    price: 90,
    desc: 'Limpeza e proteção do compartimento do motor',
  ),
  Servico(id: 'farois', grp: 'Estética e cuidados', name: 'Polimento de Faróis', price: 140, desc: 'Recupera a transparência dos faróis'),
  Servico(
    id: 'couro',
    grp: 'Estética e cuidados',
    name: 'Hidratação de Couro',
    price: 180,
    desc: 'Limpeza e hidratação dos bancos de couro',
    only: 'Carro',
  ),
  Servico(
    id: 'bancos',
    grp: 'Estética e cuidados',
    name: 'Higienização de Bancos',
    price: 240,
    desc: 'Limpeza e higienização de estofados',
    only: 'Carro',
  ),
  Servico(
    id: 'higien',
    grp: 'Estética e cuidados',
    name: 'Higienização Profunda',
    price: 310,
    desc: 'Limpeza profunda e higienização do veículo',
  ),
  Servico(
    id: 'polimento',
    grp: 'Estética e cuidados',
    name: 'Polimento Técnico',
    price: 380,
    desc: 'Correção de riscos leves e brilho na pintura',
  ),
  Servico(
    id: 'cristal',
    grp: 'Estética e cuidados',
    name: 'Cristalização de Pintura',
    price: 450,
    desc: 'Proteção e brilho duradouro da pintura',
  ),
];

/// Uma cena do tour 360° (foto equirretangular 2:1).
class Cena360 {
  final String t, src;
  const Cena360(this.t, this.src);
}

/// Uma foto própria da unidade.
class FotoUnidade {
  final String src, t, credit;
  const FotoUnidade(this.src, {this.t = '', this.credit = ''});
}

/// Uma unidade FMU onde a lavagem acontece.
class Unidade {
  final String id, addr;
  final double lat, lng;

  /// true enquanto o endereço não estiver confirmado — o app avisa "localização aproximada".
  final bool approx;

  /// Fotos da unidade (arquivos em assets/ ou URLs). Vazio = fotos de lugares conhecidos perto (Wikipédia).
  final List<FotoUnidade> photos;

  /// Foto(s) 360° da unidade. Vazio = Google Street View do endereço.
  final List<Cena360> pano;

  /// Direção inicial da câmera no Street View (0 = norte, 90 = leste, 180 = sul, 270 = oeste).
  final int heading;
  const Unidade(
    this.id, {
    this.addr = '',
    required this.lat,
    required this.lng,
    this.approx = false,
    this.photos = const [],
    this.pano = const [],
    this.heading = 0,
  });
  String get city => '${id.replaceFirst('FMU ', '')} · São Paulo/SP';
}

/* ===== CONFIGURE AQUI OS LOCAIS: MAPA, FOTOS E TOUR 360° =====
   addr   : endereço mostrado no app
   lat,lng: posição do marcador (no Google Maps, clique com o botão direito no local para copiar as coordenadas)
   approx : true enquanto o endereço não estiver confirmado — o app avisa "localização aproximada"
   photos : fotos da unidade, ex.: [FotoUnidade('assets/fotos/liberdade-1.jpg')] (declare a pasta no pubspec.yaml) ou URLs.
            Sem fotos, o app mostra lugares conhecidos perto da unidade, com fotos da Wikipédia/Wikimedia Commons.
   pano   : foto 360° da unidade (equirretangular, proporção 2:1), ex.: [Cena360('Recepção', 'https://.../recepcao-360.jpg')].
            Sem pano, o tour usa o Google Street View do endereço.
   heading: direção inicial da câmera no Street View */
const List<Unidade> unidades = [
  Unidade('FMU Liberdade', addr: 'Av. da Liberdade, 899 — Liberdade', lat: -23.56054, lng: -46.63813),
  Unidade('FMU Brigadeiro/Liberdade', addr: 'Av. Brigadeiro Luís Antônio, 1089 — Bela Vista', lat: -23.55946, lng: -46.64211),
  Unidade('FMU Santo Amaro', addr: 'Av. Santo Amaro, 1239 — Vila Nova Conceição', lat: -23.59513, lng: -46.67291),
  Unidade('FMU Vila Mariana', addr: 'Av. Lins de Vasconcelos, 3406 — Vila Mariana', lat: -23.5889, lng: -46.6338, approx: true),
  Unidade('FMU Vila Mariana II', lat: -23.5837, lng: -46.63274, approx: true),
  Unidade('FMU Vergueiro', addr: 'Rua Vergueiro, 107 — Liberdade', lat: -23.56304, lng: -46.63876, approx: true),
  Unidade('FMU Itaim Bibi', addr: 'Rua Iguatemi, 306 — Itaim Bibi', lat: -23.584, lng: -46.68255),
  Unidade('FMU Morumbi', addr: 'Av. Morumbi, 501 — Morumbi', lat: -23.57952, lng: -46.70598),
  Unidade('FMU Centro', lat: -23.5503, lng: -46.63395, approx: true),
];

/* Mapa: flutter_map + mapa público do OpenStreetMap (gratuito, sem chave, para volume baixo de acessos).
   Para outro provedor de mapas, troque mapTiles e mapAttr. */
const mapTiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const mapAttr = 'OpenStreetMap';

/* Fotos da região: lugares da Wikipédia perto da unidade + foto principal de cada um no Wikimedia Commons (APIs abertas, sem chave) */
const wikiNear =
    'https://pt.wikipedia.org/w/api.php?action=query&format=json&origin=*&generator=geosearch&ggsnamespace=0&ggslimit=40&prop=pageimages&piprop=name';
const commonsFiles =
    'https://commons.wikimedia.org/w/api.php?action=query&format=json&origin=*&prop=imageinfo&iiprop=url%7Cmime%7Csize%7Cextmetadata&iiextmetadatafilter=Artist%7CLicenseShortName&iiurlwidth=500&titles=';

/// Opcional: chave da Google Maps Embed API (gratuita). Vazio = Street View incorporado sem chave.
const gmapsKey = '';

/// Horários de 1 em 1 hora, das 08:00 às 17:00.
final List<String> slots = List.generate(10, (i) => '${(8 + i).toString().padLeft(2, '0')}:00');
const Map<String, List<String>> subs = {
  'Carro': ['Sedan', 'Hatch', 'SUV'],
  'Moto': ['Custom', 'Esportiva'],
};
const List<String> cores = ['Branco', 'Preto', 'Prata', 'Cinza', 'Vermelho', 'Azul', 'Verde', 'Amarelo', 'Marrom', 'Laranja'];
const List<String> statuses = ['Aguardando', 'Iniciando', 'Em Lavagem', 'Com Problema', 'Concluído'];
const List<String> statusesAll = [...statuses, 'Cancelado'];

/* ===== BANCO NA NUVEM (Supabase) =====
   Preencha as duas linhas abaixo (Supabase > Project Settings > API) para os dados serem compartilhados entre os aparelhos.
   Vazias, o app funciona só com o armazenamento do aparelho, como antes. Use SÓ a chave pública (anon/publishable), nunca a service_role.
   Com o Supabase ligado, colaboradores e admin entram com e-mail + senha criados no Supabase (e-mail = nome@staffDomain,
   admin = admin@staffDomain) e as senhas abaixo (adminPass, staffPass) deixam de valer. Passo a passo: docs/BANCO-DE-DADOS.md
   Para compilar uma versão só local (sem nuvem), use: flutter build ... --dart-define=SUPABASE_URL=
   O endereço e a chave também podem ser trocados na compilação: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=... */
const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://pyrjayhjxfbicireohfp.supabase.co',
); /* projeto "Carwash" */
const supabaseKey = String.fromEnvironment(
  'SUPABASE_KEY',
  defaultValue: 'sb_publishable_0dEGPuJ6mY0mlkTbK1feog_hLPeKDp3',
); /* chave pública */
const staffDomain = 'carwash.app';

/* ===== CONTA DE DEMONSTRAÇÃO (cliente) =====
   Já existe no Supabase (docs/supabase-conta-demo.sql) e é criada sozinha no modo só local.
   Na tela de login, "Usar a conta de demonstração" entra direto com ela. */
const demoEmail = 'demo@carwash.app';
const demoSenha = 'Demo@2026';
const demoNome = 'Cliente Demonstração';
const demoCelular = '(11) 99999-2026';

/// Senha dos clientes de exemplo do botão "Carregar dados de demonstração" (modo só local).
const demoSenhaExemplos = 'Demo@2026';

const adminPass = 'Admin@2026';
const List<String> staff = ['Eziel', 'Guilherme', 'Murilo', 'Eduarda', 'Lucas'];
String staffPass(String n) => '$n@2026';

/// E-mail de contato mostrado ao cliente.
const supportEmail = 'murilosantos0933@gmail.com';

/// Endereço do código-fonte (link no rodapé da tela de login).
const sourceUrl = 'https://github.com/labdogui/Carwash-Alpha';

/* ===== CONFIGURE AQUI O SEU PIX =====
   pixKey : sua chave Pix (e-mail, CPF/CNPJ só com números, celular no formato +5511999999999 ou chave aleatória)
   pixName: nome de quem recebe (até 25 letras, MAIÚSCULAS, sem acento)
   pixCity: cidade (até 15 letras, MAIÚSCULAS, sem acento)
   Enquanto a chave abaixo não for trocada, o app fica em modo demonstração (pagamento simulado). */
const pixKey = 'pix@carwash.example';
const pixName = 'CARWASH';
const pixCity = 'SAO PAULO';
const pixDemo = pixKey == 'pix@carwash.example';
const pixMinutes = 15;
