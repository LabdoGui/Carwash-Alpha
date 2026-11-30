/// Configurações do app. A chave do Supabase é a pública (publishable): pode ficar no código.
/// Para trocar de projeto sem editar o código:
/// `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...`
class AppConfig {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://pyrjayhjxfbicireohfp.supabase.co',
  );
  static const supabaseKey = String.fromEnvironment(
    'SUPABASE_KEY',
    defaultValue: 'sb_publishable_0dEGPuJ6mY0mlkTbK1feog_hLPeKDp3',
  );

  /// Colaboradores e administrador entram com nome@staffDomain (usuários criados no Supabase).
  static const staffDomain = 'carwash.app';
  static const staffNames = ['Eziel', 'Guilherme', 'Murilo', 'Eduarda', 'Lucas'];
  static String staffEmail(String name) => '${name.toLowerCase()}@$staffDomain';
  static const adminEmail = 'admin@$staffDomain';

  static const supportEmail = 'murilosantos0933@gmail.com';

  /// Pix em modo demonstração enquanto a chave for a fictícia.
  static const pixKey = 'pix@carwash.example';
  static const pixName = 'CARWASH';
  static const pixCity = 'SAO PAULO';
  static bool get pixDemo => pixKey == 'pix@carwash.example';

  /// Reserva do horário enquanto o cliente finaliza o pedido.
  static const holdMinutes = 15;

  /// Horários de 1 em 1 hora, das 08:00 às 17:00.
  static final slots = List.generate(10, (i) => '${(8 + i).toString().padLeft(2, '0')}:00');

  static const vehicleCategories = {
    'Carro': ['Sedan', 'Hatch', 'SUV'],
    'Moto': ['Custom', 'Esportiva'],
  };
  static const colors = [
    'Branco', 'Preto', 'Prata', 'Cinza', 'Vermelho',
    'Azul', 'Verde', 'Amarelo', 'Marrom', 'Laranja',
  ];
}

/// Andamento da lavagem.
class Status {
  static const waiting = 'Aguardando';
  static const starting = 'Iniciando';
  static const washing = 'Em Lavagem';
  static const problem = 'Com Problema';
  static const done = 'Concluído';
  static const canceled = 'Cancelado';

  /// Os que o colaborador pode escolher.
  static const staffOptions = [starting, washing, problem, done];
  static const all = [waiting, starting, washing, problem, done, canceled];
}

class Pay {
  static const pix = 'pix';
  static const card = 'cartao';
  static const local = 'local';

  static String label(String p) => switch (p) {
        pix => 'Pix',
        card => 'Cartão',
        _ => 'Pagar no local',
      };
}
