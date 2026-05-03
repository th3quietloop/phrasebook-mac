import Foundation

struct BuaComEntry: Sendable, Hashable {
    let vietnamese: String
    let english: String
    let romanization: String
    let audioFilename: String
}

enum BuaComSeed {
    static let entries: [BuaComEntry] = [
        BuaComEntry(vietnamese: "Con chào Mẹ", english: "Hi Mom", romanization: "kawn chow may", audioFilename: "01_con_chao_me.m4a"),
        BuaComEntry(vietnamese: "Con chào Ba", english: "Hi Dad", romanization: "kawn chow ba", audioFilename: "02_con_chao_ba.m4a"),
        BuaComEntry(vietnamese: "Cảm ơn Mẹ", english: "Thank you Mom", romanization: "kahm un may", audioFilename: "03_cam_on_me.m4a"),
        BuaComEntry(vietnamese: "Cảm ơn Ba", english: "Thank you Dad", romanization: "kahm un ba", audioFilename: "04_cam_on_ba.m4a"),
        BuaComEntry(vietnamese: "Ngon quá", english: "Very tasty", romanization: "ngon kwa", audioFilename: "05_ngon_qua.m4a"),
        BuaComEntry(vietnamese: "Con no rồi", english: "I am full", romanization: "kawn no roy", audioFilename: "06_con_no_roi.m4a"),
        BuaComEntry(vietnamese: "Cho con xin một chút", english: "Can I have a little", romanization: "chaw kawn sin moht choot", audioFilename: "07_cho_con_xin_mot_chut.m4a"),
        BuaComEntry(vietnamese: "Mẹ ăn cơm chưa", english: "Have you eaten yet, Mom", romanization: "may an kuhm chuh-a", audioFilename: "08_me_an_com_chua.m4a"),
        BuaComEntry(vietnamese: "Mời Mẹ ăn cơm", english: "Please eat, Mom", romanization: "moy may an kuhm", audioFilename: "09_moi_me_an_com.m4a"),
        BuaComEntry(vietnamese: "Mời Ba ăn cơm", english: "Please eat, Dad", romanization: "moy ba an kuhm", audioFilename: "10_moi_ba_an_com.m4a"),
        BuaComEntry(vietnamese: "Để con phụ", english: "Let me help", romanization: "day kawn foo", audioFilename: "11_de_con_phu.m4a"),
        BuaComEntry(vietnamese: "Để con rửa chén", english: "Let me wash the dishes", romanization: "day kawn ruh-a chen", audioFilename: "12_de_con_rua_chen.m4a"),
        BuaComEntry(vietnamese: "Cho con thêm một chút", english: "A little more please", romanization: "chaw kawn tem moht choot", audioFilename: "13_cho_con_them_mot_chut.m4a"),
        BuaComEntry(vietnamese: "Con thương Mẹ", english: "I love you, Mom", romanization: "kawn thoo-uhng may", audioFilename: "14_con_thuong_me.m4a"),
        BuaComEntry(vietnamese: "Con thương Ba", english: "I love you, Dad", romanization: "kawn thoo-uhng ba", audioFilename: "15_con_thuong_ba.m4a"),
        BuaComEntry(vietnamese: "Mẹ nấu ngon quá", english: "Mom cooks so well", romanization: "may now ngon kwa", audioFilename: "16_me_nau_ngon_qua.m4a"),
        BuaComEntry(vietnamese: "Cho con miếng nữa", english: "Another piece please", romanization: "chaw kawn mee-ung nuh-a", audioFilename: "17_cho_con_mieng_nua.m4a"),
        BuaComEntry(vietnamese: "Con xin lỗi", english: "I am sorry", romanization: "kawn sin loy", audioFilename: "18_con_xin_loi.m4a"),
        BuaComEntry(vietnamese: "Dạ", english: "Yes (polite)", romanization: "ya", audioFilename: "19_da.m4a"),
        BuaComEntry(vietnamese: "Dạ không", english: "No (polite)", romanization: "ya khohng", audioFilename: "20_da_khong.m4a"),
        BuaComEntry(vietnamese: "Mẹ uống nước không", english: "Want some water, Mom", romanization: "may oo-uhng nuhk khohng", audioFilename: "21_me_uong_nuoc_khong.m4a"),
        BuaComEntry(vietnamese: "Để con lấy", english: "Let me get it", romanization: "day kawn lay", audioFilename: "22_de_con_lay.m4a"),
        BuaComEntry(vietnamese: "Em bé đang ngủ", english: "The baby is sleeping", romanization: "em beh dang ngoo", audioFilename: "23_em_be_dang_ngu.m4a"),
        BuaComEntry(vietnamese: "Con dìa rồi", english: "I am back", romanization: "kawn yee-a roy", audioFilename: "24_con_dia_roi.m4a"),
        BuaComEntry(vietnamese: "Hẹn gặp lại Mẹ", english: "See you again, Mom", romanization: "hen gahp lai may", audioFilename: "25_hen_gap_lai_me.m4a")
    ]
}
