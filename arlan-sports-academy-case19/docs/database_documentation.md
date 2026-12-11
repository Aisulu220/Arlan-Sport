# Дерекқор құрылымы

Дерекқор — sports_case19, схема — academy19. Барлық 15 кестеде id бастапқы кілті бар. Толық байланыстар docs/erd.png диаграммасында және database/01_create_tables.sql файлында көрсетілген.

| Кесте | Мақсаты | Негізгі байланыстары |
|---|---|---|
| athletes | Спортшының аты, туған күні, қаласы, тіркелуі | — |
| sports | Спорт түрлерінің атауы, форматы және сипаттамасы | — |
| coaches | Жаттықтырушының біліктілігі мен тәжірибесі | sport_id → sports |
| facilities | Спорт кешендері мен сыйымдылығы | — |
| teams | Команда, деңгей, жаттықтырушы, орын саны | sports, coaches |
| team_members | Командаға кіру және шығу күндері, рөл | teams, athletes |
| competitions | Жарыс, күні, деңгейі және орны | sports, facilities |
| competition_categories | Жас шегі мен бағалау ережесі | competition_id → competitions |
| results | Қатысушының орны мен ұпайы | competition_categories, athletes, team_members |
| awards | Нәтижеге тіркелген медаль | result_id → results және UNIQUE |
| training_sessions | Жаттығудың уақыты, орны және күйі | teams, coaches, facilities |
| attendance | Спортшының әр жаттығуға қатысуы | training_sessions, athletes |
| memberships | Абонемент мерзімі, құны мен күйі | athlete_id → athletes |
| payments | Төлем сомасы, күні және әдісі | membership_id → memberships |
| medical_clearances | Медициналық рұқсаттың мерзімі мен күйі | athlete_id → athletes |

athletes және teams арасында көптен көпке байланыс бар. team_members оны екі 1:N байланысқа бөледі. left_on IS NULL шарты белсенді мүшелікті көрсетеді. Жеке индекс бір команда мен бір спортшының тек бір белсенді мүшелігін сақтайды.

attendance кестесіндегі UNIQUE(session_id, athlete_id) бір жаттығуда бір спортшының қатысуын бір рет тіркейді. awards.result_id бір жарыс нәтижесіне бір ғана медаль жазуға мүмкіндік береді.

attendance_rates көрінісі аяқталған жаттығулардағы белгіленген қатысуды есептейді. membership_balance төлемдерді абонемент бойынша жинақтап, қалған соманы көрсетеді.
