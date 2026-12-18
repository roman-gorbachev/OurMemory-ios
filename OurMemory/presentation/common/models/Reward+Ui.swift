import SwiftUI

extension Reward {
    var imageName: String {
        switch self {
        case .redBanner:
            return "redZnamya"
        case .suvorovFirst, .suvorovSecond:
            return "suvorov1"
        case .lenin:
            return "lenin"
        case .heroUssr:
            return "gerojSssr"
        case .partisan:
            return "partizan"
        case .victoryOverGermany:
            return "zaPobeduGermany"
        case .patrioticWar:
            return "otechWar"
        case .redStar:
            return "redStar"
        case .badgeOfHonour:
            return "ordenZnakPocheta"
        case .forCourage:
            return "zaOtvagu"
        case .peoplesArtist:
            return "narodnyArtist"
        case .twentyYearsRedArmy:
            return "twentyYearsRedArmy"
        case .labourRedBanner:
            return "labourRedBanner"
        case .kutuzovSecond:
            return "kutuzov2"
        default:
            return "rewardPlaceholder"
        }
    }

    var imageURL: URL? {
        switch self {
        case .forBattleMerit:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/a/a0/Medal_for_Merit_in_Combat.jpg")
        case .francyskSkaryna:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/f/f9/Franciska_Skaryny_-_medal_Bielarusi.jpg")
        case .defenceOfCaucasus:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/6/69/Medal_defense_of_Caucasus.jpg")
        case .victoryOverJapan:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/f/f9/Victory_Against_Japan_OBVERSE.jpg")
        case .meritoriousLabour:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/9/97/Medal_For_Valiant_Labour_during_the_Great_Patriotic_War_1941-1945_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .thirtyYearsSovietArmyNavy:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/7/7b/30YSAF.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .partisanFirst:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/2/21/Medal_Partisan_of_the_Patriotic_War_1st_class_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .defenceOfMoscow:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/0/05/Defense_of_Moscow_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .defenceOfOdessa:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/f/f2/Defence_of_Odessa_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .georgeCrossSecond:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/6/64/Georg_Crest_2nd_degree_both_sides.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .georgeCrossThird:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/7/72/Cross_of_St_George_3rd_class.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .georgeCrossFourth:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/b/be/Georg_Crest_4th_degree_both_sides.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .kutuzovFirst:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/3/39/OrderOfKutuzov1st.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .defenceOfStalingrad:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/d/dc/Defense_of_Stalingrad_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .captureOfBudapest:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/4/4f/Capture_of_Budapest_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .captureOfVienna:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/3/33/Capture_of_Vienna_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .bohdanKhmelnytskyFirst:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/a/a4/Order_of_Bogdan_Khmelnitskiy_1st_Class.png?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .patrioticWarFirst:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/1/1c/Order_of_the_Patriotic_War_%281st_class%29.png?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .patrioticWarSecond:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/6/60/OPatWar_2nd.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .alexanderNevsky:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/a/a8/Sasha_Nevsky.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .honoraryRailwayWorker:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/6/63/%D0%97%D0%BD%D0%B0%D0%BA-_%D0%9F%D0%BE%D1%87%D0%B5%D1%82%D0%BD%D0%BE%D0%BC%D1%83_%D0%B6%D0%B5%D0%BB%D0%B5%D0%B7%D0%BD%D0%BE%D0%B4%D0%BE%D1%80%D0%BE%D0%B6%D0%BD%D0%B8%D0%BA%D1%83.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .defenceOfLeningrad:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/4/49/Defence_of_Leningrad_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .leningrad250ThAnniversary:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/e/e8/Medal250Leningrad.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .leninBirthCentenary:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/4/41/100_years_Lenin_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .twentyYearsOfVictory:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/1/14/20yearsvictory.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .thirtyYearsOfVictory:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/8/8e/30yearsvictory.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .fortyYearsOfVictory:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/5/57/40yearsvictory.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .veteranOfUssrArmedForces:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/6/62/MVeterVSA.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .fortyYearsUssrArmedForces:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/9/97/40_years_armed_forces_of_the_USSR_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .fiftyYearsUssrArmedForces:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/9/95/50_years_armed_forces_of_the_USSR_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .sixtyYearsUssrArmedForces:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/9/92/60YSAF.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        case .moscow800ThAnniversary:
            return URL(string: "https://upload.wikimedia.org/wikipedia/commons/c/c3/800th_anniversary_of_Moscow_OBVERSE.jpg?utm_source=commons.wikimedia.org&utm_campaign=imageinfo&utm_content=original")
        default:
            return nil
        }
    }

    var imageSource: URL? {
        switch self {
        case .forBattleMerit:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Medal_for_Merit_in_Combat.jpg")
        case .francyskSkaryna:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Franciska_Skaryny_-_medal_Bielarusi.jpg")
        case .twentyYearsRedArmy:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Medal_%C2%AB20_Years_Since_the_Creation_of_the_Worker%27s_and_Peasants%27_Red_Army%C2%BB.jpg")
        case .defenceOfCaucasus:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Medal_defense_of_Caucasus.jpg")
        case .labourRedBanner:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Order_of_Red_Banner_of_Labor_thumb.png")
        case .victoryOverJapan:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Victory_Against_Japan_OBVERSE.jpg")
        case .meritoriousLabour:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Medal_For_Valiant_Labour_during_the_Great_Patriotic_War_1941-1945_OBVERSE.jpg")
        case .thirtyYearsSovietArmyNavy:
            return URL(string: "https://commons.wikimedia.org/wiki/File:30YSAF.jpg")
        case .partisanFirst:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Medal_Partisan_of_the_Patriotic_War_1st_class_OBVERSE.jpg")
        case .defenceOfMoscow:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Defense_of_Moscow_OBVERSE.jpg")
        case .defenceOfOdessa:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Defence_of_Odessa_OBVERSE.jpg")
        case .georgeCrossSecond:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Georg_Crest_2nd_degree_both_sides.jpg")
        case .georgeCrossThird:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Cross_of_St_George_3rd_class.jpg")
        case .georgeCrossFourth:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Georg_Crest_4th_degree_both_sides.jpg")
        case .kutuzovFirst:
            return URL(string: "https://commons.wikimedia.org/wiki/File:OrderOfKutuzov1st.jpg")
        case .defenceOfStalingrad:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Defense_of_Stalingrad_OBVERSE.jpg")
        case .captureOfBudapest:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Capture_of_Budapest_OBVERSE.jpg")
        case .captureOfVienna:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Capture_of_Vienna_OBVERSE.jpg")
        case .bohdanKhmelnytskyFirst:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Order_of_Bogdan_Khmelnitskiy_1st_Class.png")
        case .patrioticWarFirst:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Order_of_the_Patriotic_War_(1st_class).png")
        case .patrioticWarSecond:
            return URL(string: "https://commons.wikimedia.org/wiki/File:OPatWar_2nd.jpg")
        case .alexanderNevsky:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Sasha_Nevsky.jpg")
        case .honoraryRailwayWorker:
            return URL(string: "https://commons.wikimedia.org/wiki/File:%D0%97%D0%BD%D0%B0%D0%BA-_%D0%9F%D0%BE%D1%87%D0%B5%D1%82%D0%BD%D0%BE%D0%BC%D1%83_%D0%B6%D0%B5%D0%BB%D0%B5%D0%B7%D0%BD%D0%BE%D0%B4%D0%BE%D1%80%D0%BE%D0%B6%D0%BD%D0%B8%D0%BA%D1%83.jpg")
        case .defenceOfLeningrad:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Defence_of_Leningrad_OBVERSE.jpg")
        case .leningrad250ThAnniversary:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Medal250Leningrad.jpg")
        case .leninBirthCentenary:
            return URL(string: "https://commons.wikimedia.org/wiki/File:100_years_Lenin_OBVERSE.jpg")
        case .twentyYearsOfVictory:
            return URL(string: "https://commons.wikimedia.org/wiki/File:20yearsvictory.jpg")
        case .thirtyYearsOfVictory:
            return URL(string: "https://commons.wikimedia.org/wiki/File:30yearsvictory.jpg")
        case .fortyYearsOfVictory:
            return URL(string: "https://commons.wikimedia.org/wiki/File:40yearsvictory.jpg")
        case .veteranOfUssrArmedForces:
            return URL(string: "https://commons.wikimedia.org/wiki/File:MVeterVSA.jpg")
        case .fortyYearsUssrArmedForces:
            return URL(string: "https://commons.wikimedia.org/wiki/File:40_years_armed_forces_of_the_USSR_OBVERSE.jpg")
        case .fiftyYearsUssrArmedForces:
            return URL(string: "https://commons.wikimedia.org/wiki/File:50_years_armed_forces_of_the_USSR_OBVERSE.jpg")
        case .sixtyYearsUssrArmedForces:
            return URL(string: "https://commons.wikimedia.org/wiki/File:60YSAF.jpg")
        case .moscow800ThAnniversary:
            return URL(string: "https://commons.wikimedia.org/wiki/File:800th_anniversary_of_Moscow_OBVERSE.jpg")
        case .kutuzovSecond:
            return URL(string: "https://commons.wikimedia.org/wiki/File:Order_of_Mikhail_Kutuzov_2nd_class_2nd_type.png")
        default:
            return nil
        }
    }

    var nameKey: LocalizedStringKey {
        return LocalizedStringKey(nameResource)
    }

    var nameResource: String {
        switch self {
        case .redBanner:
            return "red_znamya"
        case .suvorovFirst:
            return "suvorov_1"
        case .suvorovSecond:
            return "suvorov_2"
        case .lenin:
            return "lenin"
        case .heroUssr:
            return "geroj_sssr"
        case .partisan:
            return "partizan"
        case .victoryOverGermany:
            return "za_pobedu_germany"
        case .patrioticWar:
            return "otech_war"
        case .redStar:
            return "red_star"
        case .badgeOfHonour:
            return "orden_znak_pocheta"
        case .forCourage:
            return "za_otvagu"
        case .peoplesArtist:
            return "narodny_artist"
        case .forBattleMerit:
            return "for_battle_merit"
        case .francyskSkaryna:
            return "francysk_skaryna"
        case .twentyYearsRedArmy:
            return "twenty_years_red_army"
        case .defenceOfCaucasus:
            return "defence_of_caucasus"
        case .labourRedBanner:
            return "labour_red_banner"
        case .victoryOverJapan:
            return "victory_over_japan"
        case .defenceOfMinsk:
            return "defence_of_minsk"
        case .meritoriousLabour:
            return "meritorious_labour"
        case .thirtyYearsSovietArmyNavy:
            return "thirty_years_soviet_army_navy"
        case .partisanFirst:
            return "partisan_first"
        case .defenceOfMoscow:
            return "defence_of_moscow"
        case .defenceOfOdessa:
            return "defence_of_odessa"
        case .georgeCrossSecond:
            return "george_cross_second"
        case .georgeCrossThird:
            return "george_cross_third"
        case .georgeCrossFourth:
            return "george_cross_fourth"
        case .kutuzovFirst:
            return "kutuzov_first"
        case .defenceOfStalingrad:
            return "defence_of_stalingrad"
        case .captureOfBudapest:
            return "capture_of_budapest"
        case .captureOfVienna:
            return "capture_of_vienna"
        case .bohdanKhmelnytskyFirst:
            return "bohdan_khmelnytsky_first"
        case .patrioticWarFirst:
            return "patriotic_war_first"
        case .patrioticWarSecond:
            return "patriotic_war_second"
        case .alexanderNevsky:
            return "alexander_nevsky"
        case .honoraryRailwayWorker:
            return "honorary_railway_worker"
        case .saintAnna:
            return "saint_anna"
        case .saintStanislaus:
            return "saint_stanislaus"
        case .saintVladimir:
            return "saint_vladimir"
        case .legionOfHonour:
            return "legion_of_honour"
        case .saintsMauriceAndLazarus:
            return "saints_maurice_and_lazarus"
        case .defenceOfLeningrad:
            return "defence_of_leningrad"
        case .leningrad250ThAnniversary:
            return "leningrad_250th_anniversary"
        case .leninBirthCentenary:
            return "lenin_birth_centenary"
        case .twentyYearsOfVictory:
            return "twenty_years_of_victory"
        case .thirtyYearsOfVictory:
            return "thirty_years_of_victory"
        case .fortyYearsOfVictory:
            return "forty_years_of_victory"
        case .veteranOfUssrArmedForces:
            return "veteran_of_ussr_armed_forces"
        case .fortyYearsUssrArmedForces:
            return "forty_years_ussr_armed_forces"
        case .fiftyYearsUssrArmedForces:
            return "fifty_years_ussr_armed_forces"
        case .sixtyYearsUssrArmedForces:
            return "sixty_years_ussr_armed_forces"
        case .moscow800ThAnniversary:
            return "moscow_800th_anniversary"
        case .kutuzovSecond:
            return "kutuzov_second"
        }
    }
}
