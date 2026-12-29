// Names of the cities the app's own translations do not carry.
const K = 'Manama|Muscat|Sanaa|Gaza|Damascus|Rabat|Mogadishu|Ankara|Tehran|Jakarta|Kuala Lumpur|Islamabad|Karachi|Dhaka|Berlin|Madrid|Moscow|Chicago|Toronto|Sydney|Delhi|Nairobi|Dar es Salaam|Los Angeles'.split('|');
const V = {
  fr: 'Manama|Mascate|Sanaa|Gaza|Damas|Rabat|Mogadiscio|Ankara|Téhéran|Jakarta|Kuala Lumpur|Islamabad|Karachi|Dacca|Berlin|Madrid|Moscou|Chicago|Toronto|Sydney|Delhi|Nairobi|Dar es Salam|Los Angeles',
  es: 'Manama|Mascate|Saná|Gaza|Damasco|Rabat|Mogadiscio|Ankara|Teherán|Yakarta|Kuala Lumpur|Islamabad|Karachi|Daca|Berlín|Madrid|Moscú|Chicago|Toronto|Sídney|Delhi|Nairobi|Dar es-Salam|Los Ángeles',
  de: 'Manama|Maskat|Sanaa|Gaza|Damaskus|Rabat|Mogadischu|Ankara|Teheran|Jakarta|Kuala Lumpur|Islamabad|Karatschi|Dhaka|Berlin|Madrid|Moskau|Chicago|Toronto|Sydney|Delhi|Nairobi|Daressalam|Los Angeles',
  tr: 'Manama|Maskat|Sana|Gazze|Şam|Rabat|Mogadişu|Ankara|Tahran|Cakarta|Kuala Lumpur|İslamabad|Karaçi|Dakka|Berlin|Madrid|Moskova|Chicago|Toronto|Sidney|Delhi|Nairobi|Darüsselam|Los Angeles',
  ru: 'Манама|Маскат|Сана|Газа|Дамаск|Рабат|Могадишо|Анкара|Тегеран|Джакарта|Куала-Лумпур|Исламабад|Карачи|Дакка|Берлин|Мадрид|Москва|Чикаго|Торонто|Сидней|Дели|Найроби|Дар-эс-Салам|Лос-Анджелес',
  id: 'Manama|Muskat|Sanaa|Gaza|Damaskus|Rabat|Mogadishu|Ankara|Teheran|Jakarta|Kuala Lumpur|Islamabad|Karachi|Dhaka|Berlin|Madrid|Moskwa|Chicago|Toronto|Sydney|Delhi|Nairobi|Dar es Salaam|Los Angeles',
  ms: 'Manama|Muscat|Sana’a|Gaza|Damsyik|Rabat|Mogadishu|Ankara|Tehran|Jakarta|Kuala Lumpur|Islamabad|Karachi|Dhaka|Berlin|Madrid|Moscow|Chicago|Toronto|Sydney|Delhi|Nairobi|Dar es Salaam|Los Angeles',
  ur: 'منامہ|مسقط|صنعاء|غزہ|دمشق|رباط|موغادیشو|انقرہ|تہران|جکارتہ|کوالالمپور|اسلام آباد|کراچی|ڈھاکہ|برلن|میڈرڈ|ماسکو|شکاگو|ٹورنٹو|سڈنی|دہلی|نیروبی|دارالسلام|لاس اینجلس',
  fa: 'منامه|مسقط|صنعا|غزه|دمشق|رباط|موگادیشو|آنکارا|تهران|جاکارتا|کوالالامپور|اسلام‌آباد|کراچی|داکا|برلین|مادرید|مسکو|شیکاگو|تورنتو|سیدنی|دهلی|نایروبی|دارالسلام|لس‌آنجلس',
  bn: 'মানামা|মাস্কাট|সানা|গাজা|দামেস্ক|রাবাত|মোগাদিশু|আঙ্কারা|তেহরান|জাকার্তা|কুয়ালালামপুর|ইসলামাবাদ|করাচি|ঢাকা|বার্লিন|মাদ্রিদ|মস্কো|শিকাগো|টরন্টো|সিডনি|দিল্লি|নাইরোবি|দারুস সালাম|লস অ্যাঞ্জেলেস',
  sw: 'Manama|Muscat|Sanaa|Gaza|Dameski|Rabat|Mogadishu|Ankara|Tehran|Jakarta|Kuala Lumpur|Islamabad|Karachi|Dhaka|Berlin|Madrid|Moscow|Chicago|Toronto|Sydney|Delhi|Nairobi|Dar es Salaam|Los Angeles',
};
export const cityNames = Object.fromEntries(Object.entries(V).map(([l, s]) => { const v = s.split('|'); if (v.length !== K.length) throw new Error('city names: ' + l); return [l, Object.fromEntries(K.map((k, i) => [k, v[i]]))]; }));
