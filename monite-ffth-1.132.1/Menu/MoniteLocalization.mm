// Menu/MoniteLocalization.mm

#import "MoniteLocalization.h"
#include "obfuscate.h"

#ifndef OBF_C
// Converte o ay::obfuscated_data para const char* antes de usar
#define OBF_C(lit) ((const char *)AY_OBFUSCATE(lit))
#endif

/// Mapa em memória: langCode -> { englishKey -> translatedValue }
NSMutableDictionary<NSString *, NSDictionary<NSString *, NSString *> *> *gLangServerStrings;
/// Lista de línguas disponíveis (meta local)
NSArray<NSDictionary<NSString *, NSString *> *> *gLangAvailable;
/// Código do idioma atualmente selecionado (ex: "en", "pt-BR", "vi-VN", "es-ES")
NSString *gLangCurrentCode;

/// Chave usada no NSUserDefaults APENAS para guardar o código do idioma
static NSString *const kMoniteLangCodeUDKey = @"MoniteLangCode";

#pragma mark - Built-in translations (embed no binário)

//
// pt-BR
//
static NSDictionary<NSString *, NSString *> *MoniteBuiltinStrings_ptBR(void) {
    static NSDictionary<NSString *, NSString *> *dict;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        dict = @{
            // --- Aimbot / toggles básicos ---
            @(OBF_C("Aimbot")): @(OBF_C("Aimbot")),
            @(OBF_C("Off")): @(OBF_C("Off")),
            @(OBF_C("Vectored")): @(OBF_C("Vectored")),
            @(OBF_C("Silent")): @(OBF_C("Silent")),
            @(OBF_C("Ignore Bots")): @(OBF_C("Ignorar bots")),
            @(OBF_C("Ignore Knocked")): @(OBF_C("Ignorar derrubados")),
            @(OBF_C("Only Visible")): @(OBF_C("Apenas visíveis")),
            @(OBF_C("Ignore Frozen")): @(OBF_C("Ignorar congelados")),
            @(OBF_C("Ignore In Vehicle")): @(OBF_C("Ignorar em veículo")),
            @(OBF_C("Closest to Player")): @(OBF_C("Mais próximo do jogador")),
            @(OBF_C("Closest to Crosshair")): @(OBF_C("Mais próximo da mira")),
            @(OBF_C("Head")): @(OBF_C("Cabeça")),
            @(OBF_C("Neck")): @(OBF_C("Pescoço")),
            @(OBF_C("Chest")): @(OBF_C("Peito")),
            @(OBF_C("Always")): @(OBF_C("Sempre")),
            @(OBF_C("Only When Shooting")): @(OBF_C("Apenas ao atirar")),
            @(OBF_C("Only When Aiming")): @(OBF_C("Apenas ao mirar")),
            @(OBF_C("Only When Walking")): @(OBF_C("Apenas ao andar")),
            @(OBF_C("Only When Crouching")): @(OBF_C("Apenas agachado")),
            @(OBF_C("Aim Mode")): @(OBF_C("Modo de mira")),
            @(OBF_C("Target Bone")): @(OBF_C("Parte do corpo")),
            @(OBF_C("Aim Trigger")): @(OBF_C("Disparo do aim")),
            @(OBF_C("FOV")): @(OBF_C("FOV")),
            @(OBF_C("Aim Speed")): @(OBF_C("Velocidade do aim")),
            @(OBF_C("Silent Target Mode")): @(OBF_C("Modo de alvo do Silent")),

            // --- Visuals ---
            @(OBF_C("Enable ESP")): @(OBF_C("Ativar ESP")),
            @(OBF_C("Circle FOV")): @(OBF_C("Círculo do FOV")),
            @(OBF_C("Lines")): @(OBF_C("Linhas")),
            @(OBF_C("Boxes")): @(OBF_C("Caixas")),
            @(OBF_C("Skeleton")): @(OBF_C("Esqueleto")),
            @(OBF_C("Health")): @(OBF_C("Vida")),
            @(OBF_C("Names")): @(OBF_C("Nomes")),
            @(OBF_C("Enemies Counter")): @(OBF_C("Contador de inimigos")),

            // --- Weapon / recoil ---
            @(OBF_C("No Recoil")): @(OBF_C("Sem recuo")),
            @(OBF_C("Fast Swap Weapon")): @(OBF_C("Troca rápida de arma")),
            @(OBF_C("Fast Reload")): @(OBF_C("Recarregamento rápido")),

            // --- Match ---
            @(OBF_C("Hide on Spectate")): @(OBF_C("Ocultar em espectador")),
            @(OBF_C("Report Guard")): @(OBF_C("Proteção contra denúncias")),

            // --- Misc / Pro features ---
            @(OBF_C("Force 120 FPS")): @(OBF_C("Forçar 120 FPS")),
            @(OBF_C("AimKill should only be used in CS/CS Ranked mode. If you use it in Battle Royale, the game may apply sanctions to your account.")):
                @(OBF_C("O AimKill deve ser usado apenas no modo CS/CS Ranqueado. Se você usar no Battle Royale, o jogo pode aplicar sanções à sua conta.")),
            @(OBF_C("Aim Kill")): @(OBF_C("Aim Kill")),
            @(OBF_C("Reset Guest")): @(OBF_C("Resetar convidado")),
            @(OBF_C("Enable Blood In India")): @(OBF_C("Ativar sangue na Índia")),
            @(OBF_C("Teleport (8m)")): @(OBF_C("Teleporte (8 m)")),
            @(OBF_C("Fast Medkit")): @(OBF_C("Kit médico rápido")),
            @(OBF_C("Fast Run With Weapon")): @(OBF_C("Correr rápido com arma")),
            @(OBF_C("Fly Players")): @(OBF_C("Jogadores voando")),
            @(OBF_C("Free Move")): @(OBF_C("Movimento livre")),
            @(OBF_C("Dash")):        @(OBF_C("Impulso")),
            @(OBF_C("Ghost")):     @(OBF_C("Fantasma")),
            @(OBF_C("Fast Parachute")): @(OBF_C("Paraquedas rápido")),
@(OBF_C("Back Jump")): @(OBF_C("Pulo para trás")),
@(OBF_C("Reveal Hidden Enemies")): @(OBF_C("Revelar inimigos ocultos")),

            // --- Settings ---
            @(OBF_C("Stream Mode")): @(OBF_C("Modo de stream")),
            @(OBF_C("Language")): @(OBF_C("Idioma")),
            @(OBF_C("Normal")): @(OBF_C("Normal")),
            @(OBF_C("High")): @(OBF_C("Alto")),
            @(OBF_C("Performance Mode")): @(OBF_C("Modo de desempenho")),
            @(OBF_C("Accent Color")): @(OBF_C("Cor de destaque")),
            @(OBF_C("Save Settings")): @(OBF_C("Salvar configurações")),
            @(OBF_C("Restore Settings")): @(OBF_C("Restaurar configurações")),
            @(OBF_C("Show FPS in Dynamic Island")): @(OBF_C("Mostrar FPS na Dynamic Island")),

            // --- Tempo restante / conta ---
            @(OBF_C("Time left: ")): @(OBF_C("Tempo restante: ")),
            @(OBF_C("Time left: unknown")): @(OBF_C("Tempo restante: desconhecido")),
            @(OBF_C("%d %@")): @(OBF_C("%d %@")),
            @(OBF_C("day")): @(OBF_C("dia")),
            @(OBF_C("days")): @(OBF_C("dias")),
            @(OBF_C("hour")): @(OBF_C("hora")),
            @(OBF_C("hours")): @(OBF_C("horas")),
            @(OBF_C("minute")): @(OBF_C("minuto")),
            @(OBF_C("minutes")): @(OBF_C("minutos")),
            @(OBF_C("second")): @(OBF_C("segundo")),
            @(OBF_C("seconds")): @(OBF_C("segundos")),
            @(OBF_C("Plan: ")): @(OBF_C("Plano: ")),
            @(OBF_C("PRO")): @(OBF_C("PRO")),
            @(OBF_C("BASIC")): @(OBF_C("BÁSICO")),
            @(OBF_C("UNKNOWN")): @(OBF_C("DESCONHECIDO")),
            @(OBF_C("Build created on %@ (local time)")): @(OBF_C("Build criada em %@ (hora local)")),
            @(OBF_C("This build is version %@ (build %@), %@ for game version %@.")):
                @(OBF_C("Este build é a versão %@ (build %@), %@ para a versão %@ do jogo.")),

            // --- Cores ---
            @(OBF_C("Blue")): @(OBF_C("Azul")),
            @(OBF_C("Bright Orange")): @(OBF_C("Laranja vivo")),
            @(OBF_C("Brown")): @(OBF_C("Marrom")),
            @(OBF_C("Cyan")): @(OBF_C("Ciano")),
            @(OBF_C("Gray")): @(OBF_C("Cinza")),
            @(OBF_C("Green")): @(OBF_C("Verde")),
            @(OBF_C("Indigo")): @(OBF_C("Índigo")),
            @(OBF_C("Magenta")): @(OBF_C("Magenta")),
            @(OBF_C("Mint")): @(OBF_C("Menta")),
            @(OBF_C("Orange")): @(OBF_C("Laranja")),
            @(OBF_C("Pink")): @(OBF_C("Rosa")),
            @(OBF_C("Purple")): @(OBF_C("Roxo")),
            @(OBF_C("Red")): @(OBF_C("Vermelho")),
            @(OBF_C("Teal")): @(OBF_C("Verde-azulado")),
            @(OBF_C("Yellow")): @(OBF_C("Amarelo")),

            // --- Feedback de settings ---
            @(OBF_C("All settings were saved successfully")): @(OBF_C("Todas as configurações foram salvas com sucesso")),
            @(OBF_C("Defaults restored successfully")): @(OBF_C("Padrões restaurados com sucesso")),
            @(OBF_C("Restored")): @(OBF_C("Restaurado")),
            @(OBF_C("Saved")): @(OBF_C("Salvo")),

            // --- Tabs do menu ---
            @(OBF_C("ACCOUNT")): @(OBF_C("CONTA")),
            @(OBF_C("AIMBOT")): @(OBF_C("AIMBOT")),
            @(OBF_C("BUILD")): @(OBF_C("COMPILAÇÃO")),
            @(OBF_C("MATCH")): @(OBF_C("PARTIDA")),
            @(OBF_C("MISC")): @(OBF_C("DIVERSOS")),
            @(OBF_C("SETTINGS")): @(OBF_C("CONFIGURAÇÕES")),
            @(OBF_C("VISUALS")): @(OBF_C("VISUAIS")),
            @(OBF_C("WEAPON")): @(OBF_C("ARMA")),

            // Conta (plano + expiração)
            @(OBF_C("This subscription uses the ")): @(OBF_C("Esta assinatura utiliza o plano ")),
            @(OBF_C(" plan and expires in: ")): @(OBF_C(" e expira em: ")),
            @(OBF_C(" plan.")): @(OBF_C(".")),
            @(OBF_C(" Expiration time: unknown")): @(OBF_C(" Tempo de expiração: desconhecido")),

            // Header / pesquisa
            @(OBF_C("Search...")): @(OBF_C("Pesquisar...")),
            @(OBF_C("New")): @(OBF_C("Novo")),
            @(OBF_C("No options found in \"%@\".")): @(OBF_C("Nenhuma opção encontrada em \"%@\"."))
        };
    });
    return dict;
}

//
// vi-VN
//
static NSDictionary<NSString *, NSString *> *MoniteBuiltinStrings_viVN(void) {
    static NSDictionary<NSString *, NSString *> *dict;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        dict = @{

            // --- Aimbot / toggles básicos ---
            @(OBF_C("Aimbot")): @(OBF_C("Aimbot")),
            @(OBF_C("Off")): @(OBF_C("Off")),
            @(OBF_C("Vectored")): @(OBF_C("Vectored")),
            @(OBF_C("Silent")): @(OBF_C("Silent")),
            @(OBF_C("Ignore Bots")): @(OBF_C("Bỏ qua bot")),
            @(OBF_C("Ignore Knocked")): @(OBF_C("Bỏ qua địch bị knock")),
            @(OBF_C("Only Visible")): @(OBF_C("Chỉ mục tiêu nhìn thấy")),
            @(OBF_C("Ignore Frozen")): @(OBF_C("Bỏ qua bị đóng băng")),
            @(OBF_C("Ignore In Vehicle")): @(OBF_C("Bỏ qua địch trên xe")),
            @(OBF_C("Closest to Player")): @(OBF_C("Gần người chơi nhất")),
            @(OBF_C("Closest to Crosshair")): @(OBF_C("Gần tâm ngắm nhất")),
            @(OBF_C("Head")): @(OBF_C("Đầu")),
            @(OBF_C("Neck")): @(OBF_C("Cổ")),
            @(OBF_C("Chest")): @(OBF_C("Ngực")),
            @(OBF_C("Always")): @(OBF_C("Luôn luôn")),
            @(OBF_C("Only When Shooting")): @(OBF_C("Chỉ khi bắn")),
            @(OBF_C("Only When Aiming")): @(OBF_C("Chỉ khi ngắm")),
            @(OBF_C("Only When Walking")): @(OBF_C("Chỉ khi đi bộ")),
            @(OBF_C("Only When Crouching")): @(OBF_C("Chỉ khi ngồi")),
            @(OBF_C("Aim Mode")): @(OBF_C("Chế độ aim")),
            @(OBF_C("Target Bone")): @(OBF_C("Vị trí ngắm")),
            @(OBF_C("Aim Trigger")): @(OBF_C("Kích hoạt aim")),
            @(OBF_C("FOV")): @(OBF_C("FOV")),
            @(OBF_C("Aim Speed")): @(OBF_C("Tốc độ aim")),
            @(OBF_C("Silent Target Mode")): @(OBF_C("Chế độ mục tiêu Silent")),

            // --- Visuals ---
            @(OBF_C("Enable ESP")): @(OBF_C("Bật ESP")),
            @(OBF_C("Circle FOV")): @(OBF_C("Vòng FOV")),
            @(OBF_C("Lines")): @(OBF_C("Đường kẻ")),
            @(OBF_C("Boxes")): @(OBF_C("Khung")),
            @(OBF_C("Skeleton")): @(OBF_C("Khung xương")),
            @(OBF_C("Health")): @(OBF_C("Máu")),
            @(OBF_C("Names")): @(OBF_C("Tên")),
            @(OBF_C("Enemies Counter")): @(OBF_C("Đếm kẻ địch")),

            // --- Weapon / recoil ---
            @(OBF_C("No Recoil")): @(OBF_C("Không giật")),
            @(OBF_C("Fast Swap Weapon")): @(OBF_C("Đổi súng nhanh")),
            @(OBF_C("Fast Reload")): @(OBF_C("Nạp đạn nhanh")),

            // --- Match ---
            @(OBF_C("Hide on Spectate")): @(OBF_C("Ẩn khi bị xem")),
            @(OBF_C("Report Guard")): @(OBF_C("Chống báo cáo")),

            // --- Misc / Pro features ---
            @(OBF_C("Force 120 FPS")): @(OBF_C("Ép 120 FPS")),
            @(OBF_C("AimKill should only be used in CS/CS Ranked mode. If you use it in Battle Royale, the game may apply sanctions to your account.")):
                @(OBF_C("AimKill chỉ nên dùng trong chế độ CS/CS Rank. Nếu dùng trong Battle Royale, game có thể phạt tài khoản của bạn.")),
            @(OBF_C("Aim Kill")): @(OBF_C("Aim Kill")),
            @(OBF_C("Reset Guest")): @(OBF_C("Reset khách")),
            @(OBF_C("Enable Blood In India")): @(OBF_C("Bật máu tại Ấn Độ")),
            @(OBF_C("Teleport (8m)")): @(OBF_C("Dịch chuyển (8 m)")),
            @(OBF_C("Fast Medkit")): @(OBF_C("Dùng med nhanh")),
            @(OBF_C("Fast Run With Weapon")): @(OBF_C("Chạy nhanh khi cầm súng")),
            @(OBF_C("Fly Players")): @(OBF_C("Bay người chơi")),
            @(OBF_C("Free Move")): @(OBF_C("Di chuyển tự do")),
            @(OBF_C("Dash")):        @(OBF_C("Lao nhanh")),
            @(OBF_C("Ghost")):     @(OBF_C("Tàng hình")),
            @(OBF_C("Fast Parachute")): @(OBF_C("Nhảy dù nhanh")),
@(OBF_C("Back Jump")): @(OBF_C("Nhảy lùi")),
@(OBF_C("Reveal Hidden Enemies")): @(OBF_C("Hiện kẻ địch ẩn")),

            // --- Settings ---
            @(OBF_C("Stream Mode")): @(OBF_C("Chế độ stream")),
            @(OBF_C("Language")): @(OBF_C("Ngôn ngữ")),
            @(OBF_C("Normal")): @(OBF_C("Bình thường")),
            @(OBF_C("High")): @(OBF_C("Cao")),
            @(OBF_C("Performance Mode")): @(OBF_C("Chế độ hiệu năng")),
            @(OBF_C("Accent Color")): @(OBF_C("Màu nhấn")),
            @(OBF_C("Save Settings")): @(OBF_C("Lưu cài đặt")),
            @(OBF_C("Restore Settings")): @(OBF_C("Khôi phục cài đặt")),
            @(OBF_C("Show FPS in Dynamic Island")): @(OBF_C("Hiển thị FPS trong Dynamic Island")),

            // --- Tempo restante / conta ---
            @(OBF_C("Time left: ")): @(OBF_C("Thời gian còn lại: ")),
            @(OBF_C("Time left: unknown")): @(OBF_C("Thời gian còn lại: không rõ")),
            @(OBF_C("%d %@")): @(OBF_C("%d %@")),
            @(OBF_C("day")): @(OBF_C("ngày")),
            @(OBF_C("days")): @(OBF_C("ngày")),
            @(OBF_C("hour")): @(OBF_C("giờ")),
            @(OBF_C("hours")): @(OBF_C("giờ")),
            @(OBF_C("minute")): @(OBF_C("phút")),
            @(OBF_C("minutes")): @(OBF_C("phút")),
            @(OBF_C("second")): @(OBF_C("giây")),
            @(OBF_C("seconds")): @(OBF_C("giây")),
            @(OBF_C("Plan: ")): @(OBF_C("Gói: ")),
            @(OBF_C("PRO")): @(OBF_C("PRO")),
            @(OBF_C("BASIC")): @(OBF_C("BASIC")),
            @(OBF_C("UNKNOWN")): @(OBF_C("KHÔNG RÕ")),
            @(OBF_C("Build created on %@ (local time)")): @(OBF_C("Build tạo lúc %@ (giờ địa phương)")),
            @(OBF_C("This build is version %@ (build %@), %@ for game version %@.")):
                @(OBF_C("Build này là phiên bản %@ (build %@), %@ cho phiên bản game %@.")),

            // --- Cores ---
            @(OBF_C("Blue")): @(OBF_C("Xanh dương")),
            @(OBF_C("Bright Orange")): @(OBF_C("Cam sáng")),
            @(OBF_C("Brown")): @(OBF_C("Nâu")),
            @(OBF_C("Cyan")): @(OBF_C("Xanh cyan")),
            @(OBF_C("Gray")): @(OBF_C("Xám")),
            @(OBF_C("Green")): @(OBF_C("Xanh lá")),
            @(OBF_C("Indigo")): @(OBF_C("Chàm")),
            @(OBF_C("Magenta")): @(OBF_C("Hồng tím")),
            @(OBF_C("Mint")): @(OBF_C("Xanh bạc hà")),
            @(OBF_C("Orange")): @(OBF_C("Cam")),
            @(OBF_C("Pink")): @(OBF_C("Hồng")),
            @(OBF_C("Purple")): @(OBF_C("Tím")),
            @(OBF_C("Red")): @(OBF_C("Đỏ")),
            @(OBF_C("Teal")): @(OBF_C("Xanh ngọc")),
            @(OBF_C("Yellow")): @(OBF_C("Vàng")),

            // --- Feedback de settings ---
            @(OBF_C("All settings were saved successfully")): @(OBF_C("Đã lưu tất cả cài đặt thành công")),
            @(OBF_C("Defaults restored successfully")): @(OBF_C("Đã khôi phục cài đặt mặc định")),
            @(OBF_C("Restored")): @(OBF_C("Đã khôi phục")),
            @(OBF_C("Saved")): @(OBF_C("Đã lưu")),

            // --- Tabs do menu ---
            @(OBF_C("ACCOUNT")): @(OBF_C("TÀI KHOẢN")),
            @(OBF_C("AIMBOT")): @(OBF_C("AIMBOT")),
            @(OBF_C("BUILD")): @(OBF_C("BIÊN SOẠN")),
            @(OBF_C("MATCH")): @(OBF_C("TRẬN")),
            @(OBF_C("MISC")): @(OBF_C("KHÁC")),
            @(OBF_C("SETTINGS")): @(OBF_C("CÀI ĐẶT")),
            @(OBF_C("STREAMER MODE")): @(OBF_C("STREAMER MODE")),
            @(OBF_C("ESP")): @(OBF_C("ESP")),
            @(OBF_C("VISUALS")): @(OBF_C("HIỂN THỊ")),
            @(OBF_C("Mizze Blue")): @(OBF_C("Xanh Mizze")),
            @(OBF_C("WEAPON")): @(OBF_C("VŨ KHÍ")),

            // Conta (plano + expiração)
            @(OBF_C("This subscription uses the ")): @(OBF_C("Gói đăng ký này sử dụng gói ")),
            @(OBF_C(" plan and expires in: ")): @(OBF_C(" và sẽ hết hạn trong: ")),
            @(OBF_C(" plan.")): @(OBF_C(".")),
            @(OBF_C(" Expiration time: unknown")): @(OBF_C(" Thời gian hết hạn: không xác định")),

            // Header / pesquisa
            @(OBF_C("Search...")): @(OBF_C("Tìm kiếm...")),
            @(OBF_C("New")): @(OBF_C("Mới")),
            @(OBF_C("No options found in \"%@\".")): @(OBF_C("Không tìm thấy tùy chọn nào trong \"%@\"."))

        };
    });
    return dict;
}

//
// es-ES
//
static NSDictionary<NSString *, NSString *> *MoniteBuiltinStrings_esES(void) {
    static NSDictionary<NSString *, NSString *> *dict;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        dict = @{

            // --- Aimbot / toggles básicos ---
            @(OBF_C("Aimbot")): @(OBF_C("Aimbot")),
            @(OBF_C("Off")): @(OBF_C("Off")),
            @(OBF_C("Vectored")): @(OBF_C("Vectored")),
            @(OBF_C("Silent")): @(OBF_C("Silent")),
            @(OBF_C("Ignore Bots")): @(OBF_C("Ignorar bots")),
            @(OBF_C("Ignore Knocked")): @(OBF_C("Ignorar derribados")),
            @(OBF_C("Only Visible")): @(OBF_C("Solo visibles")),
            @(OBF_C("Ignore Frozen")): @(OBF_C("Ignorar congelados")),
            @(OBF_C("Ignore In Vehicle")): @(OBF_C("Ignorar en vehículo")),
            @(OBF_C("Closest to Player")): @(OBF_C("Más cercano al jugador")),
            @(OBF_C("Closest to Crosshair")): @(OBF_C("Más cercano a la mira")),
            @(OBF_C("Head")): @(OBF_C("Cabeza")),
            @(OBF_C("Neck")): @(OBF_C("Cuello")),
            @(OBF_C("Chest")): @(OBF_C("Pecho")),
            @(OBF_C("Always")): @(OBF_C("Siempre")),
            @(OBF_C("Only When Shooting")): @(OBF_C("Solo al disparar")),
            @(OBF_C("Only When Aiming")): @(OBF_C("Solo al apuntar")),
            @(OBF_C("Only When Walking")): @(OBF_C("Solo al caminar")),
            @(OBF_C("Only When Crouching")): @(OBF_C("Solo agachado")),
            @(OBF_C("Aim Mode")): @(OBF_C("Modo de apuntado")),
            @(OBF_C("Target Bone")): @(OBF_C("Parte del cuerpo")),
            @(OBF_C("Aim Trigger")): @(OBF_C("Disparo del aim")),
            @(OBF_C("FOV")): @(OBF_C("FOV")),
            @(OBF_C("Aim Speed")): @(OBF_C("Velocidad del aim")),
            @(OBF_C("Silent Target Mode")): @(OBF_C("Modo de objetivo Silent")),

            // --- Visuals ---
            @(OBF_C("Enable ESP")): @(OBF_C("Activar ESP")),
            @(OBF_C("Circle FOV")): @(OBF_C("Círculo del FOV")),
            @(OBF_C("Lines")): @(OBF_C("Líneas")),
            @(OBF_C("Boxes")): @(OBF_C("Cajas")),
            @(OBF_C("Skeleton")): @(OBF_C("Esqueleto")),
            @(OBF_C("Health")): @(OBF_C("Vida")),
            @(OBF_C("Names")): @(OBF_C("Nombres")),
            @(OBF_C("Enemies Counter")): @(OBF_C("Contador de enemigos")),

            // --- Weapon / recoil ---
            @(OBF_C("No Recoil")): @(OBF_C("Sin retroceso")),
            @(OBF_C("Fast Swap Weapon")): @(OBF_C("Cambio rápido de arma")),
            @(OBF_C("Fast Reload")): @(OBF_C("Recarga rápida")),

            // --- Match ---
            @(OBF_C("Hide on Spectate")): @(OBF_C("Ocultar en espectador")),
            @(OBF_C("Report Guard")): @(OBF_C("Protección contra reportes")),

            // --- Misc / Pro features ---
            @(OBF_C("Force 120 FPS")): @(OBF_C("Forzar 120 FPS")),
            @(OBF_C("AimKill should only be used in CS/CS Ranked mode. If you use it in Battle Royale, the game may apply sanctions to your account.")):
                @(OBF_C("AimKill solo debe usarse en el modo CS/CS Ranked. Si lo usas en Battle Royale, el juego puede aplicar sanciones a tu cuenta.")),
            @(OBF_C("Aim Kill")): @(OBF_C("Aim Kill")),
            @(OBF_C("Reset Guest")): @(OBF_C("Restablecer invitado")),
            @(OBF_C("Enable Blood In India")): @(OBF_C("Activar sangre en India")),
            @(OBF_C("Teleport (8m)")): @(OBF_C("Teletransporte (8 m)")),
            @(OBF_C("Fast Medkit")): @(OBF_C("Botiquín rápido")),
            @(OBF_C("Fast Run With Weapon")): @(OBF_C("Correr rápido con arma")),
            @(OBF_C("Fly Players")): @(OBF_C("Jugadores voladores")),
            @(OBF_C("Free Move")): @(OBF_C("Movimiento libre")),
            @(OBF_C("Dash")):        @(OBF_C("Impulso")),
            @(OBF_C("Ghost")):     @(OBF_C("Fantasma")),
            @(OBF_C("Fast Parachute")): @(OBF_C("Paracaídas rápido")),
@(OBF_C("Back Jump")): @(OBF_C("Salto hacia atrás")),
@(OBF_C("Reveal Hidden Enemies")): @(OBF_C("Revelar enemigos ocultos")),

            // --- Settings ---
            @(OBF_C("Stream Mode")): @(OBF_C("Modo streaming")),
            @(OBF_C("Language")): @(OBF_C("Idioma")),
            @(OBF_C("Normal")): @(OBF_C("Normal")),
            @(OBF_C("High")): @(OBF_C("Alto")),
            @(OBF_C("Performance Mode")): @(OBF_C("Modo de rendimiento")),
            @(OBF_C("Accent Color")): @(OBF_C("Color de acento")),
            @(OBF_C("Save Settings")): @(OBF_C("Guardar ajustes")),
            @(OBF_C("Restore Settings")): @(OBF_C("Restaurar ajustes")),
            @(OBF_C("Show FPS in Dynamic Island")): @(OBF_C("Mostrar FPS en Dynamic Island")),

            // --- Tempo restante / conta ---
            @(OBF_C("Time left: ")): @(OBF_C("Tiempo restante: ")),
            @(OBF_C("Time left: unknown")): @(OBF_C("Tiempo restante: desconocido")),
            @(OBF_C("%d %@")): @(OBF_C("%d %@")),
            @(OBF_C("day")): @(OBF_C("día")),
            @(OBF_C("days")): @(OBF_C("días")),
            @(OBF_C("hour")): @(OBF_C("hora")),
            @(OBF_C("hours")): @(OBF_C("horas")),
            @(OBF_C("minute")): @(OBF_C("minuto")),
            @(OBF_C("minutes")): @(OBF_C("minutos")),
            @(OBF_C("second")): @(OBF_C("segundo")),
            @(OBF_C("seconds")): @(OBF_C("segundos")),
            @(OBF_C("Plan: ")): @(OBF_C("Plan: ")),
            @(OBF_C("PRO")): @(OBF_C("PRO")),
            @(OBF_C("BASIC")): @(OBF_C("BÁSICO")),
            @(OBF_C("UNKNOWN")): @(OBF_C("DESCONOCIDO")),
            @(OBF_C("Build created on %@ (local time)")): @(OBF_C("Build creada el %@ (hora local)")),
            @(OBF_C("This build is version %@ (build %@), %@ for game version %@.")):
                @(OBF_C("Este build es la versión %@ (build %@), %@ para la versión %@ del juego.")),

            // --- Cores ---
            @(OBF_C("Blue")): @(OBF_C("Azul")),
            @(OBF_C("Bright Orange")): @(OBF_C("Naranja brillante")),
            @(OBF_C("Brown")): @(OBF_C("Marrón")),
            @(OBF_C("Cyan")): @(OBF_C("Cian")),
            @(OBF_C("Gray")): @(OBF_C("Gris")),
            @(OBF_C("Green")): @(OBF_C("Verde")),
            @(OBF_C("Indigo")): @(OBF_C("Índigo")),
            @(OBF_C("Magenta")): @(OBF_C("Magenta")),
            @(OBF_C("Mint")): @(OBF_C("Menta")),
            @(OBF_C("Orange")): @(OBF_C("Naranja")),
            @(OBF_C("Pink")): @(OBF_C("Rosa")),
            @(OBF_C("Purple")): @(OBF_C("Morado")),
            @(OBF_C("Red")): @(OBF_C("Rojo")),
            @(OBF_C("Teal")): @(OBF_C("Verde azulado")),
            @(OBF_C("Yellow")): @(OBF_C("Amarillo")),

            // --- Feedback de settings ---
            @(OBF_C("All settings were saved successfully")): @(OBF_C("Todos los ajustes se guardaron correctamente")),
            @(OBF_C("Defaults restored successfully")): @(OBF_C("Ajustes predeterminados restaurados correctamente")),
            @(OBF_C("Restored")): @(OBF_C("Restaurado")),
            @(OBF_C("Saved")): @(OBF_C("Guardado")),

            // --- Tabs do menu ---
            @(OBF_C("ACCOUNT")): @(OBF_C("CUENTA")),
            @(OBF_C("AIMBOT")): @(OBF_C("AIMBOT")),
            @(OBF_C("BUILD")): @(OBF_C("COMPILACIÓN")),
            @(OBF_C("MATCH")): @(OBF_C("PARTIDA")),
            @(OBF_C("MISC")): @(OBF_C("VARIOS")),
            @(OBF_C("SETTINGS")): @(OBF_C("AJUSTES")),
            @(OBF_C("VISUALS")): @(OBF_C("VISUALES")),
            @(OBF_C("WEAPON")): @(OBF_C("ARMA")),

            // Conta (plano + expiração)
            @(OBF_C("This subscription uses the ")): @(OBF_C("Esta suscripción utiliza el plan ")),
            @(OBF_C(" plan and expires in: ")): @(OBF_C(" y expira en: ")),
            @(OBF_C(" plan.")): @(OBF_C(".")),
            @(OBF_C(" Expiration time: unknown")): @(OBF_C(" Tiempo de expiración: desconocida")),

            // Header / pesquisa
            @(OBF_C("Search...")): @(OBF_C("Buscar...")),
             @(OBF_C("New")): @(OBF_C("Nuevo")),
            @(OBF_C("No options found in \"%@\".")): @(OBF_C("No se encontraron opciones en \"%@\"."))

        };
    });
    return dict;
}

//
// fr-FR
//
static NSDictionary<NSString *, NSString *> *MoniteBuiltinStrings_frFR(void) {
    static NSDictionary<NSString *, NSString *> *dict;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        dict = @{

            // --- Aimbot / toggles básicos ---
            @(OBF_C("Aimbot")): @(OBF_C("Aimbot")),
            @(OBF_C("Off")): @(OBF_C("Off")),
            @(OBF_C("Vectored")): @(OBF_C("Vectored")),
            @(OBF_C("Silent")): @(OBF_C("Silent")),
            @(OBF_C("Ignore Bots")): @(OBF_C("Ignorer les bots")),
            @(OBF_C("Ignore Knocked")): @(OBF_C("Ignorer les ennemis à terre")),
            @(OBF_C("Only Visible")): @(OBF_C("Uniquement visibles")),
            @(OBF_C("Ignore Frozen")): @(OBF_C("Ignorer gelés")),
            @(OBF_C("Ignore In Vehicle")): @(OBF_C("Ignorer en véhicule")),
            @(OBF_C("Closest to Player")): @(OBF_C("Le plus proche du joueur")),
            @(OBF_C("Closest to Crosshair")): @(OBF_C("Le plus proche du viseur")),
            @(OBF_C("Head")): @(OBF_C("Tête")),
            @(OBF_C("Neck")): @(OBF_C("Cou")),
            @(OBF_C("Chest")): @(OBF_C("Torse")),
            @(OBF_C("Always")): @(OBF_C("Toujours")),
            @(OBF_C("Only When Shooting")): @(OBF_C("Uniquement en tirant")),
            @(OBF_C("Only When Aiming")): @(OBF_C("Uniquement en visant")),
            @(OBF_C("Only When Walking")): @(OBF_C("Uniquement en marchant")),
            @(OBF_C("Only When Crouching")): @(OBF_C("Uniquement accroupi")),
            @(OBF_C("Aim Mode")): @(OBF_C("Mode de visée")),
            @(OBF_C("Target Bone")): @(OBF_C("Partie du corps ciblée")),
            @(OBF_C("Aim Trigger")): @(OBF_C("Déclencheur du aim")),
            @(OBF_C("FOV")): @(OBF_C("FOV")),
            @(OBF_C("Aim Speed")): @(OBF_C("Vitesse du aim")),
            @(OBF_C("Silent Target Mode")): @(OBF_C("Mode de cible Silent")),

            // --- Visuals ---
            @(OBF_C("Enable ESP")): @(OBF_C("Activer ESP")),
            @(OBF_C("Circle FOV")): @(OBF_C("Cercle de FOV")),
            @(OBF_C("Lines")): @(OBF_C("Lignes")),
            @(OBF_C("Boxes")): @(OBF_C("Boîtes")),
            @(OBF_C("Skeleton")): @(OBF_C("Squelette")),
            @(OBF_C("Health")): @(OBF_C("Vie")),
            @(OBF_C("Names")): @(OBF_C("Noms")),
            @(OBF_C("Enemies Counter")): @(OBF_C("Compteur d’ennemis")),

            // --- Weapon / recoil ---
            @(OBF_C("No Recoil")): @(OBF_C("Sans recul")),
            @(OBF_C("Fast Swap Weapon")): @(OBF_C("Changement rapide d’arme")),
            @(OBF_C("Fast Reload")): @(OBF_C("Rechargement rapide")),

            // --- Match ---
            @(OBF_C("Hide on Spectate")): @(OBF_C("Masquer en spectateur")),
            @(OBF_C("Report Guard")): @(OBF_C("Protection contre les signalements")),

            // --- Misc / Pro features ---
            @(OBF_C("Force 120 FPS")): @(OBF_C("Forcer 120 FPS")),
            @(OBF_C("AimKill should only be used in CS/CS Ranked mode. If you use it in Battle Royale, the game may apply sanctions to your account.")):
                @(OBF_C("AimKill doit être utilisé uniquement en mode CS / CS classé. Si vous l’utilisez en Battle Royale, le jeu peut sanctionner votre compte.")),
            @(OBF_C("Aim Kill")): @(OBF_C("Aim Kill")),
            @(OBF_C("Reset Guest")): @(OBF_C("Réinitialiser invité")),
            @(OBF_C("Enable Blood In India")): @(OBF_C("Activer le sang en Inde")),
            @(OBF_C("Teleport (8m)")): @(OBF_C("Téléportation (8 m)")),
            @(OBF_C("Fast Medkit")): @(OBF_C("Kit médical rapide")),
            @(OBF_C("Fast Run With Weapon")): @(OBF_C("Course rapide avec arme")),
            @(OBF_C("Fly Players")): @(OBF_C("Joueurs volants")),
            @(OBF_C("Free Move")): @(OBF_C("Mouvement libre")),
            @(OBF_C("Dash")):        @(OBF_C("Ruée")),
            @(OBF_C("Ghost")):     @(OBF_C("Fantôme")),
            @(OBF_C("Fast Parachute")): @(OBF_C("Parachute rapide")),
@(OBF_C("Back Jump")): @(OBF_C("Saut arrière")),
@(OBF_C("Reveal Hidden Enemies")): @(OBF_C("Révéler les ennemis cachés")),

            // --- Settings ---
            @(OBF_C("Stream Mode")): @(OBF_C("Mode stream")),
            @(OBF_C("Language")): @(OBF_C("Langue")),
            @(OBF_C("Normal")): @(OBF_C("Normal")),
            @(OBF_C("High")): @(OBF_C("Élevé")),
            @(OBF_C("Performance Mode")): @(OBF_C("Mode performance")),
            @(OBF_C("Accent Color")): @(OBF_C("Couleur d’accent")),
            @(OBF_C("Save Settings")): @(OBF_C("Enregistrer les réglages")),
            @(OBF_C("Restore Settings")): @(OBF_C("Restaurer les réglages")),
            @(OBF_C("Show FPS in Dynamic Island")): @(OBF_C("Afficher les FPS dans Dynamic Island")),

            // --- Tempo restante / conta ---
            @(OBF_C("Time left: ")): @(OBF_C("Temps restant : ")),
            @(OBF_C("Time left: unknown")): @(OBF_C("Temps restant : inconnu")),
            @(OBF_C("%d %@")): @(OBF_C("%d %@")),
            @(OBF_C("day")): @(OBF_C("jour")),
            @(OBF_C("days")): @(OBF_C("jours")),
            @(OBF_C("hour")): @(OBF_C("heure")),
            @(OBF_C("hours")): @(OBF_C("heures")),
            @(OBF_C("minute")): @(OBF_C("minute")),
            @(OBF_C("minutes")): @(OBF_C("minutes")),
            @(OBF_C("second")): @(OBF_C("seconde")),
            @(OBF_C("seconds")): @(OBF_C("secondes")),
            @(OBF_C("Plan: ")): @(OBF_C("Abonnement : ")),
            @(OBF_C("PRO")): @(OBF_C("PRO")),
            @(OBF_C("BASIC")): @(OBF_C("BASIC")),
            @(OBF_C("UNKNOWN")): @(OBF_C("INCONNU")),
            @(OBF_C("Build created on %@ (local time)")): @(OBF_C("Build créée le %@ (heure locale)")),
            @(OBF_C("This build is version %@ (build %@), %@ for game version %@.")):
                @(OBF_C("Ce build est la version %@ (build %@), %@ pour la version %@ du jeu.")),

            // --- Cores ---
            @(OBF_C("Blue")): @(OBF_C("Bleu")),
            @(OBF_C("Bright Orange")): @(OBF_C("Orange vif")),
            @(OBF_C("Brown")): @(OBF_C("Marron")),
            @(OBF_C("Cyan")): @(OBF_C("Cyan")),
            @(OBF_C("Gray")): @(OBF_C("Gris")),
            @(OBF_C("Green")): @(OBF_C("Vert")),
            @(OBF_C("Indigo")): @(OBF_C("Indigo")),
            @(OBF_C("Magenta")): @(OBF_C("Magenta")),
            @(OBF_C("Mint")): @(OBF_C("Menthe")),
            @(OBF_C("Orange")): @(OBF_C("Orange")),
            @(OBF_C("Pink")): @(OBF_C("Rose")),
            @(OBF_C("Purple")): @(OBF_C("Violet")),
            @(OBF_C("Red")): @(OBF_C("Rouge")),
            @(OBF_C("Teal")): @(OBF_C("Bleu-vert")),
            @(OBF_C("Yellow")): @(OBF_C("Jaune")),

            // --- Feedback de settings ---
            @(OBF_C("All settings were saved successfully")): @(OBF_C("Tous les réglages ont été enregistrés avec succès")),
            @(OBF_C("Defaults restored successfully")): @(OBF_C("Réglages par défaut restaurés avec succès")),
            @(OBF_C("Restored")): @(OBF_C("Restauré")),
            @(OBF_C("Saved")): @(OBF_C("Enregistré")),

            // --- Tabs do menu ---
            @(OBF_C("ACCOUNT")): @(OBF_C("COMPTE")),
            @(OBF_C("AIMBOT")): @(OBF_C("AIMBOT")),
            @(OBF_C("BUILD")): @(OBF_C("BUILD")),
            @(OBF_C("MATCH")): @(OBF_C("PARTIE")),
            @(OBF_C("MISC")): @(OBF_C("DIVERS")),
            @(OBF_C("SETTINGS")): @(OBF_C("RÉGLAGES")),
            @(OBF_C("VISUALS")): @(OBF_C("VISUELS")),
            @(OBF_C("WEAPON")): @(OBF_C("ARME")),

            // Conta (plano + expiração)
            @(OBF_C("This subscription uses the ")): @(OBF_C("Cet abonnement utilise le plan ")),
            @(OBF_C(" plan and expires in: ")): @(OBF_C(" et expire dans : ")),
            @(OBF_C(" plan.")): @(OBF_C(".")),
            @(OBF_C(" Expiration time: unknown")): @(OBF_C(" Heure d’expiration : inconnue")),

            // Header / pesquisa
            @(OBF_C("Search...")): @(OBF_C("Rechercher...")),
            @(OBF_C("New")): @(OBF_C("Nouveau")),
            @(OBF_C("No options found in \"%@\".")): @(OBF_C("Aucune option trouvée dans \"%@\"."))

        };
    });
    return dict;
}

//
// de-DE
//
static NSDictionary<NSString *, NSString *> *MoniteBuiltinStrings_deDE(void) {
    static NSDictionary<NSString *, NSString *> *dict;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        dict = @{

            // --- Aimbot / toggles básicos ---
            @(OBF_C("Aimbot")): @(OBF_C("Aimbot")),
            @(OBF_C("Off")): @(OBF_C("Aus")),
            @(OBF_C("Vectored")): @(OBF_C("Vektor")),
            @(OBF_C("Silent")): @(OBF_C("Silent")),
            @(OBF_C("Ignore Bots")): @(OBF_C("Bots ignorieren")),
            @(OBF_C("Ignore Knocked")): @(OBF_C("Niedergestreckte ignorieren")),
            @(OBF_C("Only Visible")): @(OBF_C("Nur sichtbare")),
            @(OBF_C("Ignore Frozen")): @(OBF_C("Eingefrorene ignorieren")),
            @(OBF_C("Ignore In Vehicle")): @(OBF_C("Im Fahrzeug ignorieren")),
            @(OBF_C("Closest to Player")): @(OBF_C("Nächst zum Spieler")),
            @(OBF_C("Closest to Crosshair")): @(OBF_C("Nächst zum Fadenkreuz")),
            @(OBF_C("Head")): @(OBF_C("Kopf")),
            @(OBF_C("Neck")): @(OBF_C("Hals")),
            @(OBF_C("Chest")): @(OBF_C("Brust")),
            @(OBF_C("Always")): @(OBF_C("Immer")),
            @(OBF_C("Only When Shooting")): @(OBF_C("Nur beim Schießen")),
            @(OBF_C("Only When Aiming")): @(OBF_C("Nur beim Zielen")),
            @(OBF_C("Only When Walking")): @(OBF_C("Nur beim Laufen")),
            @(OBF_C("Only When Crouching")): @(OBF_C("Nur in Hocke")),
            @(OBF_C("Aim Mode")): @(OBF_C("Zielmodus")),
            @(OBF_C("Target Bone")): @(OBF_C("Zielbereich")),
            @(OBF_C("Aim Trigger")): @(OBF_C("Aim-Auslöser")),
            @(OBF_C("FOV")): @(OBF_C("FOV")),
            @(OBF_C("Aim Speed")): @(OBF_C("Aim-Geschwindigkeit")),
            @(OBF_C("Silent Target Mode")): @(OBF_C("Silent-Zielmodus")),

            // --- Visuals ---
            @(OBF_C("Enable ESP")): @(OBF_C("ESP aktivieren")),
            @(OBF_C("Circle FOV")): @(OBF_C("FOV-Kreis")),
            @(OBF_C("Lines")): @(OBF_C("Linien")),
            @(OBF_C("Boxes")): @(OBF_C("Boxen")),
            @(OBF_C("Skeleton")): @(OBF_C("Skelett")),
            @(OBF_C("Health")): @(OBF_C("Leben")),
            @(OBF_C("Names")): @(OBF_C("Namen")),
            @(OBF_C("Enemies Counter")): @(OBF_C("Gegnerzähler")),

            // --- Weapon / recoil ---
            @(OBF_C("No Recoil")): @(OBF_C("Kein Rückstoß")),
            @(OBF_C("Fast Swap Weapon")): @(OBF_C("Schneller Waffenwechsel")),
            @(OBF_C("Fast Reload")): @(OBF_C("Schnelles Nachladen")),

            // --- Match ---
            @(OBF_C("Hide on Spectate")): @(OBF_C("Bei Zuschauern verstecken")),
            @(OBF_C("Report Guard")): @(OBF_C("Meldeschutz")),

            // --- Misc / Pro features ---
            @(OBF_C("Force 120 FPS")): @(OBF_C("120 FPS erzwingen")),
            @(OBF_C("AimKill should only be used in CS/CS Ranked mode. If you use it in Battle Royale, the game may apply sanctions to your account.")):
                @(OBF_C("AimKill sollte nur im CS/CS-Ranglistenmodus verwendet werden. Bei Verwendung im Battle Royale kann das Spiel deinen Account bestrafen.")),
            @(OBF_C("Aim Kill")): @(OBF_C("Aim Kill")),
            @(OBF_C("Reset Guest")): @(OBF_C("Gast zurücksetzen")),
            @(OBF_C("Enable Blood In India")): @(OBF_C("Blut in Indien aktivieren")),
            @(OBF_C("Teleport (8m)")): @(OBF_C("Teleport (8 m)")),
            @(OBF_C("Fast Medkit")): @(OBF_C("Schnelles Medkit")),
            @(OBF_C("Fast Run With Weapon")): @(OBF_C("Schnell laufen mit Waffe")),
            @(OBF_C("Fly Players")): @(OBF_C("Fliegende Spieler")),
            @(OBF_C("Free Move")): @(OBF_C("Freie Bewegung")),
            @(OBF_C("Dash")):        @(OBF_C("Sprint")),
            @(OBF_C("Ghost")):     @(OBF_C("Geist")),
            @(OBF_C("Fast Parachute")): @(OBF_C("Schneller Fallschirm")),
@(OBF_C("Back Jump")): @(OBF_C("Rückwärtssprung")),
@(OBF_C("Reveal Hidden Enemies")): @(OBF_C("Versteckte Gegner anzeigen")),

            // --- Settings ---
            @(OBF_C("Stream Mode")): @(OBF_C("Stream-Modus")),
            @(OBF_C("Language")): @(OBF_C("Sprache")),
            @(OBF_C("Normal")): @(OBF_C("Normal")),
            @(OBF_C("High")): @(OBF_C("Hoch")),
            @(OBF_C("Performance Mode")): @(OBF_C("Leistungsmodus")),
            @(OBF_C("Accent Color")): @(OBF_C("Akzentfarbe")),
            @(OBF_C("Save Settings")): @(OBF_C("Einstellungen speichern")),
            @(OBF_C("Restore Settings")): @(OBF_C("Einstellungen zurücksetzen")),
            @(OBF_C("Show FPS in Dynamic Island")): @(OBF_C("FPS in Dynamic Island anzeigen")),

            // --- Tempo restante / conta ---
            @(OBF_C("Time left: ")): @(OBF_C("Verbleibende Zeit: ")),
            @(OBF_C("Time left: unknown")): @(OBF_C("Verbleibende Zeit: unbekannt")),
            @(OBF_C("%d %@")): @(OBF_C("%d %@")),
            @(OBF_C("day")): @(OBF_C("Tag")),
            @(OBF_C("days")): @(OBF_C("Tage")),
            @(OBF_C("hour")): @(OBF_C("Stunde")),
            @(OBF_C("hours")): @(OBF_C("Stunden")),
            @(OBF_C("minute")): @(OBF_C("Minute")),
            @(OBF_C("minutes")): @(OBF_C("Minuten")),
            @(OBF_C("second")): @(OBF_C("Sekunde")),
            @(OBF_C("seconds")): @(OBF_C("Sekunden")),
            @(OBF_C("Plan: ")): @(OBF_C("Plan: ")),
            @(OBF_C("PRO")): @(OBF_C("PRO")),
            @(OBF_C("BASIC")): @(OBF_C("BASIC")),
            @(OBF_C("UNKNOWN")): @(OBF_C("UNBEKANNT")),
            @(OBF_C("Build created on %@ (local time)")): @(OBF_C("Build erstellt am %@ (Ortszeit)")),
            @(OBF_C("This build is version %@ (build %@), %@ for game version %@.")):
                @(OBF_C("Dieses Build ist Version %@ (Build %@), %@ für Spielversion %@.")),

            // --- Cores ---
            @(OBF_C("Blue")): @(OBF_C("Blau")),
            @(OBF_C("Bright Orange")): @(OBF_C("Hellorange")),
            @(OBF_C("Brown")): @(OBF_C("Braun")),
            @(OBF_C("Cyan")): @(OBF_C("Cyan")),
            @(OBF_C("Gray")): @(OBF_C("Grau")),
            @(OBF_C("Green")): @(OBF_C("Grün")),
            @(OBF_C("Indigo")): @(OBF_C("Indigo")),
            @(OBF_C("Magenta")): @(OBF_C("Magenta")),
            @(OBF_C("Mint")): @(OBF_C("Mint")),
            @(OBF_C("Orange")): @(OBF_C("Orange")),
            @(OBF_C("Pink")): @(OBF_C("Pink")),
            @(OBF_C("Purple")): @(OBF_C("Lila")),
            @(OBF_C("Red")): @(OBF_C("Rot")),
            @(OBF_C("Teal")): @(OBF_C("Türkis")),
            @(OBF_C("Yellow")): @(OBF_C("Gelb")),

            // --- Feedback de settings ---
            @(OBF_C("All settings were saved successfully")): @(OBF_C("Alle Einstellungen wurden erfolgreich gespeichert")),
            @(OBF_C("Defaults restored successfully")): @(OBF_C("Standardeinstellungen erfolgreich wiederhergestellt")),
            @(OBF_C("Restored")): @(OBF_C("Wiederhergestellt")),
            @(OBF_C("Saved")): @(OBF_C("Gespeichert")),

            // --- Tabs do menu ---
            @(OBF_C("ACCOUNT")): @(OBF_C("KONTO")),
            @(OBF_C("AIMBOT")): @(OBF_C("AIMBOT")),
            @(OBF_C("BUILD")): @(OBF_C("BUILD")),
            @(OBF_C("MATCH")): @(OBF_C("MATCH")),
            @(OBF_C("MISC")): @(OBF_C("SONSTIGES")),
            @(OBF_C("SETTINGS")): @(OBF_C("EINSTELLUNGEN")),
            @(OBF_C("VISUALS")): @(OBF_C("VISUALS")),
            @(OBF_C("WEAPON")): @(OBF_C("WAFFE")),

            // Conta (plano + expiração)
            @(OBF_C("This subscription uses the ")): @(OBF_C("Dieses Abonnement verwendet den Plan ")),
            @(OBF_C(" plan and expires in: ")): @(OBF_C(" und läuft ab in: ")),
            @(OBF_C(" plan.")): @(OBF_C(".")),
            @(OBF_C(" Expiration time: unknown")): @(OBF_C(" Ablaufzeit: unbekannt")),

            // Header / pesquisa
            @(OBF_C("Search...")): @(OBF_C("Suchen...")),
            @(OBF_C("New")): @(OBF_C("Neu")),
            @(OBF_C("No options found in \"%@\".")): @(OBF_C("Keine Optionen in \"%@\" gefunden."))
        };
    });
    return dict;
}

#pragma mark - Core

void MoniteLocalizationInitOnce(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        gLangServerStrings = [NSMutableDictionary dictionary];

        // Embutido no binário
        gLangServerStrings[@(OBF_C("pt-BR"))] = MoniteBuiltinStrings_ptBR();
        gLangServerStrings[@(OBF_C("vi-VN"))] = MoniteBuiltinStrings_viVN();
        gLangServerStrings[@(OBF_C("es-ES"))] = MoniteBuiltinStrings_esES();
        gLangServerStrings[@(OBF_C("fr-FR"))] = MoniteBuiltinStrings_frFR();
        gLangServerStrings[@(OBF_C("de-DE"))] = MoniteBuiltinStrings_deDE();

        NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
        NSString *saved = [ud stringForKey:kMoniteLangCodeUDKey];

        if (saved.length > 0) {
            if ([saved isEqualToString:@(OBF_C("pt"))]) {
                saved = @(OBF_C("pt-BR"));
            } else if ([saved isEqualToString:@(OBF_C("vi"))]) {
                saved = @(OBF_C("vi-VN"));
            } else if ([saved isEqualToString:@(OBF_C("es"))]) {
                saved = @(OBF_C("es-ES"));
            } else if ([saved isEqualToString:@(OBF_C("fr"))]) {
                saved = @(OBF_C("fr-FR"));
            } else if ([saved isEqualToString:@(OBF_C("de"))]) {
                saved = @(OBF_C("de-DE"));
            }
            gLangCurrentCode = [saved copy];
        } else {
            gLangCurrentCode = @(OBF_C("en"));
        }

        // Lista base de idiomas: fixa e local
        gLangAvailable = @[
            @{ @"code": @(OBF_C("en")),    @"name": @(OBF_C("English")) },
            @{ @"code": @(OBF_C("pt-BR")), @"name": @(OBF_C("Português")) },
            @{ @"code": @(OBF_C("vi-VN")), @"name": @(OBF_C("Tiếng Việt")) },
            @{ @"code": @(OBF_C("es-ES")), @"name": @(OBF_C("Español")) },
            @{ @"code": @(OBF_C("fr-FR")), @"name": @(OBF_C("Français")) },
            @{ @"code": @(OBF_C("de-DE")), @"name": @(OBF_C("Deutsch")) }
        ];
    });
}

BOOL MoniteHasServerStringsForCode(NSString *code) {
    if (code.length == 0) return NO;
    MoniteLocalizationInitOnce();
    NSDictionary *map = gLangServerStrings[code];
    return (map != nil && map.count > 0);
}

BOOL MoniteIsLanguageReady(void) {
    // Agora é tudo local: nunca bloqueia o menu.
    NSString *code = MoniteCurrentLanguageCode();
    if (code.length == 0 || [code isEqualToString:@"en"]) {
        return YES;
    }
    if (MoniteHasServerStringsForCode(code)) {
        return YES;
    }
    // Se não tiver mapa, cai em inglês via fallback visual.
    return YES;
}

NSString *MoniteCurrentLanguageCode(void) {
    MoniteLocalizationInitOnce();
    return gLangCurrentCode ?: @"en";
}

NSString *MoniteLocalized(NSString *english) {
    MoniteLocalizationInitOnce();
    if (english.length == 0) return @"";

    NSString *code = gLangCurrentCode ?: @"en";
    if ([code isEqualToString:@"en"]) {
        // Inglês é sempre local
        return english;
    }

    NSDictionary *map = gLangServerStrings[code];
    if (!map) return english;

    NSString *translated = map[english];
    if (translated.length > 0) return translated;

    // Fallback para inglês se não houver tradução específica
    return english;
}

NSArray<NSString *> *MoniteAvailableLanguageTitles(void) {
    MoniteLocalizationInitOnce();
    NSMutableArray<NSString *> *out = [NSMutableArray arrayWithCapacity:gLangAvailable.count];
    for (NSDictionary *entry in gLangAvailable) {
        NSString *name = entry[@"name"] ?: entry[@"code"];
        [out addObject:name];
    }
    return out;
}

NSInteger MoniteLanguageIndex(void) {
    MoniteLocalizationInitOnce();
    NSString *code = gLangCurrentCode ?: @"en";

    NSInteger idx = 0;
    NSInteger i = 0;
    for (NSDictionary *entry in gLangAvailable) {
        NSString *c = entry[@"code"];
        if ([c isEqualToString:code]) {
            idx = i;
            break;
        }
        i++;
    }
    return idx;
}

void MoniteMergeServerLanguages(NSArray<NSDictionary *> *langsMeta) {
    // Mantemos API por compatibilidade, mas agora os idiomas principais são fixos.
    MoniteLocalizationInitOnce();
    if (langsMeta.count == 0) return;

    // Se algum dia quiseres adicionar mais línguas via servidor, dá para
    // mesclar aqui sem remover en/pt-BR/vi-VN/es-ES/fr-FR/de-DE.
    NSMutableDictionary<NSString *, NSDictionary *> *byCode = [NSMutableDictionary dictionary];

    for (NSDictionary *entry in gLangAvailable) {
        NSString *code = entry[@"code"];
        if (!code) continue;
        byCode[code] = entry;
    }

    for (NSDictionary *entry in langsMeta) {
        NSString *code = entry[@"code"];
        if (code.length == 0) continue;
        if ([code isEqualToString:@(OBF_C("en"))]) continue; // já temos
        NSString *name = entry[@"name"] ?: code;
        byCode[code] = @{ @"code": code, @"name": name };
    }

    gLangAvailable = [byCode allValues];
}

void MoniteSetServerStrings(NSString *langCode,
                            NSDictionary<NSString *, NSString *> *strings) {
    // Mantemos a função, mas agora é só memória (sem persistência).
    MoniteLocalizationInitOnce();
    if (langCode.length == 0 || ![strings isKindOfClass:NSDictionary.class]) return;
    gLangServerStrings[langCode] = [strings copy];
}

void MoniteSelectLanguageAtIndex(NSInteger idx) {
    MoniteLocalizationInitOnce();

    if (gLangAvailable.count == 0) {
        gLangAvailable = @[
            @{ @"code": @"en", @"name": @"English" }
        ];
    }

    if (idx < 0 || idx >= (NSInteger)gLangAvailable.count) {
        idx = 0;
    }

    NSDictionary *entry = gLangAvailable[idx];
    NSString *code = entry[@"code"] ?: @"en";
    gLangCurrentCode = [code copy];

    NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
    [ud setObject:gLangCurrentCode forKey:kMoniteLangCodeUDKey];
    [ud synchronize];
}
