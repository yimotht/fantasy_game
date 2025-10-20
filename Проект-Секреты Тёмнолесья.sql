/* Проект «Секреты Тёмнолесья»
 * Цель проекта: изучить влияние характеристик игроков и их игровых персонажей 
 * на покупку внутриигровой валюты «райские лепестки», а также оценить 
 * активность игроков при совершении внутриигровых покупок
 * 
 * Автор: Дудаков Тимофей Сергеевич
 * Дата: 30.04.2025
*/

-- Часть 1. Исследовательский анализ данных
-- Задача 1. Исследование доли платящих игроков

-- 1.1. Доля платящих пользователей по всем данным:

--Найдем общее количество игроков, зарегестрированных в игре:
SELECT	COUNT(DISTINCT id) AS users_total,
--Подсчет платящих игроков:
	   	SUM(payer) AS user_payer_count,
--Подсчет доли платящих игроков от всех зарегистрированных игроков
	 	SUM(payer)/COUNT(DISTINCT id)::float AS payers_in_total
FROM fantasy.users;

--Результат запроса:
--users_total	user_payer_count	payers_in_total
--3929			22214				0.17687044206356353


-- 1.2. Доля платящих пользователей в разрезе расы персонажа:

--Проведем группировку данных по расам персонажей:
SELECT 	r.race AS race_name,
--Количество платящих игроков, сгруппированных по расе:
		SUM(u.payer) AS user_payer_count_by_race,
--Найдем общее количество зарегестрированных пользователей в разрезе каждой расы:
		COUNT(DISTINCT u.id) AS total_users_by_race,
--Найдем долю платящих игроков в рамках каждой расы от количества всех зарегестрированных игроков:
		SUM(u.payer)/COUNT(DISTINCT u.id)::float AS user_payer_by_race_in_total
FROM fantasy.users AS u
--Присоединим таблицу Race для извлечения имени расы персонажа
LEFT JOIN fantasy.race AS r ON r.race_id = u.race_id
--Группируем по расе:
GROUP BY r.race;

--Результат запроса:
--race_name		user_payer_count_by_race	total_users_by_race		user_payer_by_race_in_total
--Angel			229							1327					0.17256970610399397
--Demon			238							1229					0.193653376729048
--Elf			427							2501					0.17073170731707318
--Hobbit		659							3648					0.1806469298245614
--Human			1114						6328					0.17604298356510745
--Northman		626							3562					0.17574396406513196
--Orc			636							3619					0.17573915446255872


/* Доля платящих пользователей для всей игры равна ~17,7%. Рассматривая долю платящих пользователей в 
 * разрезе расы, можно отметить примерное равенство всех показателей на уровне показателя для всей игры. 
 * Однако показатели рас Demon и Hobbit оказались выше(для них данный показатель выше: 19,4% и 18,1% 
 * соответственно).
 */



-- Задача 2. Исследование внутриигровых покупок
-- 2.1. Статистические показатели по полю amount:
SELECT
--Найдем общее количество покупок:
		COUNT(amount) AS count_amount,
--<...> суммарную стоимость всех покупок:
		SUM(amount) AS sum_amount,
--<...> минимальную и максимальную стоимость покупки:
		MAX(amount) AS max_amount,
		MIN(amount) AS min_amount,
--<...> ср.значение, медиану и стандартное отклонение стоимости:
		AVG(amount) AS amg_amount,
		PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY amount) AS median_amount,
		STDDEV(amount) AS std_amount
FROM fantasy.events;

--Результат запроса:
--count_amount	sum_amount	max_amount	min_amount	amg_amount			median_amount	std_amount	
--1307678		686615040	486615.1	0.0			525.6919663589833	74.86			2517.345444427788

/*
 * Суммарно было совершено 1 307 678 покупок на общую сумму 686 615 040 ден.ед. 
 * Стоимость максимальной покупки - 486 615,1 ден.ед., минимальной - 0 ден.ед. 
 * Средняя сумма покупки примерно равна 525,69 ден.ед, что намного больше медианы - 74,86 ден.ед. 
 * Стандартное отклонение (разброс данных) составил 2517,35 ед.
 */

-- 2.2: Аномальные нулевые покупки:
--Составим СТЕ с поиском общего числа покупок
WITH count_amount AS (
	SELECT 	COUNT(amount) AS count_amount_total
	FROM fantasy.events
)
--Найдем долю "нулевых" покупок от числа общего количества покупок, с помощью подзапроса:
SELECT 	COUNT(amount) AS zero_amount,
		COUNT(amount)/(SELECT count_amount_total FROM count_amount)::float AS zero_amount_in_total
FROM fantasy.events
--Делаем фильтр на "нулевые" покупки
WHERE amount = 0;

--Результат запроса:
--zero_amount	zero_amount_in_total
--907			0.0006935958240484

/*
 * Также были выявлены аномальные покупки. Аномальной являлась покупка, сумма которой равнялась 0. 
 * Общее количество таких покупок - 907.
 */


-- 2.3: Сравнительный анализ активности платящих и неплатящих игроков:
-- Соберем информацию по каждому пользователю, составив CTE:
WITH users_info AS (
	SELECT	e.id AS user_id,
			u.payer AS payer_info, 
			COUNT(e.transaction_id) AS count_order, 
			SUM(e.amount) AS sum_amount
    FROM fantasy.events AS e
    LEFT JOIN fantasy.users AS u ON e.id = u.id
    WHERE e.amount > 0
    GROUP BY u.payer, e.id
)
SELECT	CASE --Определим название для каждого типа игроков
			WHEN payer_info = 1
				THEN 'платящие'
			WHEN payer_info = 0
				THEN 'неплатящие'
		END AS payer_type,
		--Подсчитаем общее количество игроков для группы
		COUNT(user_id) AS user_count,
		--<...> среднее количество покупок
		AVG(count_order) AS avg_count_order,
		--<...> среднюю суммарную стоимость покупок на одного игрока
		AVG(sum_amount) AS avg_sum_amount
FROM users_info 
GROUP BY payer_type;

--Результат запроса:
--payer_type	user_count	avg_count_order			avg_sum_amount
--платящие		2444		81.6800327332242226		55467.7366201961
--неплатящие	11348		97.5630066972153683		48631.73788673072

/*
 * Всех игроков можно разделить на 2 группы: “Платящие” и “Неплатящие”.  “Платящим” игроком называется 
 * игрок, который покупал валюту «райские лепестки» за реальные деньги. “Неплатящим” - игрок, 
 * который покупку валюты «райские лепестки» за реальные деньги не совершал.
 * Общее количество Платящих игроков - 2 444, Неплатящих - 11 348. Можно отметить, что среднее 
 * количество покупок у Платящих пользователей меньше, чем у Неплатящих (81,68 и 97,56 соответственно), 
 * однако средняя стоимость заказа больше (55 467,74 и 48 631,74 соответственно). 
 * Можно сделать вывод, что Платящие пользователи покупают предметы реже, 
 * однако стоимость этих предметов больше, в сравнении с Неплатящими пользователями.
 */

-- 2.4: Популярные эпические предметы:
--Составим СТЕ и подсчитаем в нем количество эпических предметов, а также количество уникальных пользователей, 
--которые хотя бы раз его купили в разрезе каждого типа эпических предметов:
WITH item_count_plus_users AS (
	SELECT 	i.game_items,
			COUNT(e.transaction_id) AS transaction_count_by_group,
			COUNT(DISTINCT e.id) AS distinct_user_count_by_group
	FROM fantasy.events AS e 
	--Присоединим таблицу предметов для получения названия каждого предмета
	LEFT JOIN fantasy.items AS i ON e.item_code=i.item_code
	GROUP BY i.game_items
	),
	--Составим СТЕ с поиском общего числа предметов и пользователей:
	total_item_count_plus_users AS  (
	SELECT	COUNT(transaction_id) AS total_transactions,
			COUNT(DISTINCT id) AS total_users
	FROM fantasy.events
	)
--В основном запросе выведем для каждого предмета общее количество внутриигровых продаж в абсолютном и относительном значениях, 
--а также доли игроков, которые хотя бы 1 раз купили предмет:
SELECT 	game_items,
		transaction_count_by_group,
		--С помощью подзапроса найдем относительные значения для каждой из групп предметов:
		transaction_count_by_group / (SELECT total_transactions FROM total_item_count_plus_users)::float AS transactions_in_total,
		distinct_user_count_by_group / (SELECT total_users FROM total_item_count_plus_users)::float AS distinct_users_in_total
FROM item_count_plus_users
--Сортировка по популярности эпического предмета среди игроков
ORDER BY transaction_count_by_group DESC;

--Результат запроса:
--game_items			transaction_count_by_group	transactions_in_total	distinct_users_in_total
--Book of Legends		1005423						0.7688612946000468		0.8841441310809831
--Bag of Holding		271875						0.2079066865084524		0.8676865076488074
--Necklace of Wisdom	13828						0.010574468638303925	0.11795838468788516
--Gems of Insight		3833						0.002931149717285142	0.06713550351627637
--Treasure Map			3183						0.0024340854552879227	0.05937794533459001
--...

/*
 * После изучения продажи эпических предметов было выявлено ТОП-5 популярных эпических предметов. 
 * Ниже представлен список данных предметов в формате: 
 * *название предмета* - *процент покупок от общего числа* -  *доля игроков хоть раз купила такой предмет*
 * 1.	Book of Legends   	76,9%  	88,4%
 * 2.	Bag of Holding    	20,8%  	86,8%
 * 3.	Necklace of Wisdom  1,1%  	11,8%
 * 4.	Gems of Insight   	0.3%   	6.7%
 * 5.	Treasure Map    	0.2%    5.9%
 */


-- Часть 2. Решение ad hoc-задач
-- Задача 1. Зависимость активности игроков от расы персонажа:
--Декомпозируем задачу на несколько подзадач. Составим несколько СТЕ:
--1 СТЕ. Подсчитаем общее количество зарегестрированных игроков по каждой расе
WITH total_users AS (
	SELECT 	r.race,
			COUNT(DISTINCT u.id) AS total_users_by_race
	FROM fantasy.race AS r
	LEFT JOIN fantasy.users AS u ON r.race_id = u.race_id
	GROUP BY r.race
	),
--2 и 3 CTE. Подсчет количества игроков, которые совершили покупку, и количество платящих игроков по расам:
	users_that_buy AS (
	SELECT 	r.race,
			COUNT(DISTINCT u.id) AS total_users_that_buy
	FROM fantasy.race AS r
	LEFT JOIN fantasy.users AS u ON u.race_id = r.race_id
	LEFT JOIN fantasy.events AS e ON u.id = e.id
	WHERE e.amount > 0
	GROUP BY r.race
	),
	payer_users_that_buy AS (
	SELECT 	r.race,
			COUNT(DISTINCT u.id) AS payer_total_users_that_buy
	FROM fantasy.race AS r
	LEFT JOIN fantasy.users AS u ON u.race_id = r.race_id
	LEFT JOIN fantasy.events AS e ON u.id = e.id
	WHERE e.amount > 0 AND u.payer = 1
	GROUP BY r.race
	),
--4 СТЕ. Сбор информации об активности игроков с учётом расы персонажа(количество покупок на одного игрока, 
--стоимость одной покупки на одного игрока, суммарная стоимость всех покупок на одного игрока):
	user_activity AS (
	SELECT	r.race,
			COUNT(e.transaction_id) AS total_buys_activity,
			SUM(e.amount) AS sum_buys_activity,
			AVG(e.amount) AS avg_buys_activity
	FROM fantasy.race AS r
	LEFT JOIN fantasy.users AS u ON u.race_id = r.race_id
	LEFT JOIN fantasy.events AS e ON u.id = e.id
	WHERE e.amount > 0
	GROUP BY r.race
	)
--Соберем всю информацию в основном запросе:
SELECT 	tu.race,
		tu.total_users_by_race,
		utb.total_users_that_buy,
		utb.total_users_that_buy/tu.total_users_by_race::float AS users_that_buy_in_total_race,--Доля покупающих юзеров от общего количества
		putb.payer_total_users_that_buy/utb.total_users_that_buy::float AS payer_users_in_buyers,--Доля платящих от совершивших покупку
		ua.total_buys_activity/utb.total_users_that_buy::float AS avg_transactions_per_user,--Среднее количество покупок на одного игрока
		ua.sum_buys_activity/ua.total_buys_activity::float AS avg_cost_per_transaction, --Средняя стоимость одной покупки на одного игрока
		ua.sum_buys_activity/utb.total_users_that_buy::float AS avg_sum_per_user --Средняя суммарная стоимость всех покупок на одного игрока
FROM total_users AS tu
LEFT JOIN users_that_buy AS utb ON utb.race = tu.race
LEFT JOIN payer_users_that_buy AS putb ON putb.race = utb.race
LEFT JOIN user_activity AS ua ON ua.race = putb.race;

--Результат запроса:
--race 		total_users_by_race 	total_users_that_buy			users_that_buy_in_total_race 	payer_users_in_buyers 		avg_transactions_per_user 	avg_cost_per_transaction 	avg_sum_per_user
--Angel		1327					820								0.6179351921627732				0.16707317073170733			106.8048780487805			455.6408312400091			48664.663414634146
--Demon		1229					737								0.5996745321399511				0.1994572591587517			77.86974219810041			529.0180170761457			41194.49660786974
--Elf		2501					1543							0.616953218712515				0.16267012313674659			78.79066753078419			682.329708654811			53761.213220998055
--Hobbit	3648					2266							0.6211622807017544				0.176963812886143			86.1288614298323			552.9108460403345			47621.58164165931
--Human		6328					3921							0.6196270543615676				0.18005610813567968			121.40219331803111			403.0710435319673			48933.708747768425
--Northman	3562					2229							0.6257720381807973				0.18214445939883356			82.10183938986093			761.4815332914401			62519.03454463885
--Orc		3619					2276							0.6289030118817353				0.17398945518453426			81.73813708260106			510.9206390161044			41761.70123022847

/*
 * Показатели конверсии покупателей очень близки (от 59.96% у Demons до 62.89% у Orcs). 
 * Различия незначительны.
 * Наибольшая Платящих пользователей среди покупателей у Demons (19.95%) и Northmen (18.21%), 
 * наименьшая у Elves (16.27%).Наблюдается повышенная  активность у Demons.
 * Средние показатели покупок:
 * ○	Количество покупок на одного игрока: лидируют Humans (121.4), остальные расы в диапазоне 77-106.
 * ○	Стоимость одной покупки на одного игрока: максимальна у Northmen (761.48), 
 * минимальна у Humans (403.07).
 * ○	Суммарная стоимость всех покупок на одного игрока: Northmen (62519) и Elves (53761) 
 * тратят больше, Orcs (41761) - меньше.
 * Гипотеза частично подтверждается, но с важными оговорками:
 * 1.	Базовая склонность к покупкам (конверсия) действительно практически одинакова для всех рас.
 * 2.	Однако интенсивность и структура покупок различается:
 * ○	Humans компенсируют низкую стоимость большим количеством транзакций.
 * ○	Orcs и Demons демонстрируют противоположные модели (Demons - больше платящих, 
 * но скромные чеки; Orcs - низкие траты).
 */

/* ОБЩИЕ ВЫВОДЫ И РЕКОМЕНДАЦИИ:
 * Анализ показал, что раса персонажа слабо влияет на общую склонность игроков к покупкам 
 * (конверсия стабильна на уровне ~60–63%), однако выявлены значимые различия в поведении 
 * платящих пользователей. Demons и Northmen демонстрируют повышенную вовлеченность 
 * (доля платящих выше среднего), а Humans и Northmen лидируют по количеству и стоимости 
 * транзакций соответственно. При этом Orcs остаются наименее прибыльной расой. Рекомендуется:
1.	Сбалансировать экономику для рас с низкими средними чеками (Orcs, Demons), например, 
через эксклюзивные предложения или бонусы за объем покупок;
2.	Усилить монетизацию популярных предметов (Book of Legends, Bag of Holding), 
добавив для них косметические или функциональные апгрейды;
3.	Исследовать причины аномалий (нулевые покупки, высокий разброс цен), 
чтобы исключить злоупотребления или технические ошибки.Оптимизация этих аспектов поможет 
увеличить средний чек и вовлеченность без нарушения баланса между расами.
 */