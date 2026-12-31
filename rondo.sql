-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 31, 2026 at 09:41 AM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `rondo`
--

-- --------------------------------------------------------

--
-- Table structure for table `admin_activity_logs`
--

CREATE TABLE `admin_activity_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `admin_user_id` bigint(20) UNSIGNED NOT NULL COMMENT 'Admin who performed the action',
  `action` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Action performed (create, update, delete, etc.)',
  `entity_type` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Type of entity affected',
  `entity_id` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'ID of affected entity',
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Human-readable description of action',
  `ip_address` varchar(45) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'IP address of admin',
  `user_agent` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Browser/client user agent',
  `request_url` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'URL of the request',
  `request_method` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'HTTP method',
  `old_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Previous values before change',
  `new_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'New values after change',
  `severity` enum('low','medium','high','critical') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'low' COMMENT 'Action severity level',
  `tags` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Additional tags for categorization',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `admin_users`
--

CREATE TABLE `admin_users` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Full name of the admin user',
  `email` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Login email address',
  `password_hash` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Bcrypt password hash',
  `role_id` bigint(20) UNSIGNED NOT NULL COMMENT 'Foreign key reference to roles table',
  `role` enum('super_admin','admin','manager','staff','viewer','content_manager','support_agent') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'staff' COMMENT 'User role for access control',
  `status` enum('active','inactive','suspended') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'active' COMMENT 'Account status',
  `permissions` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Additional granular permissions',
  `last_login_at` timestamp NULL DEFAULT NULL COMMENT 'Last successful login time',
  `password_changed_at` timestamp NULL DEFAULT NULL COMMENT 'Last password change',
  `email_verified_at` timestamp NULL DEFAULT NULL COMMENT 'Email verification timestamp',
  `two_fa_enabled` tinyint(1) NOT NULL DEFAULT 0 COMMENT 'Two-factor authentication status',
  `two_fa_secret` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'TOTP secret for 2FA',
  `failed_login_attempts` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Failed login counter',
  `locked_until` timestamp NULL DEFAULT NULL COMMENT 'Account lock expiration',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who created this user',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `admin_users`
--

INSERT INTO `admin_users` (`id`, `name`, `email`, `password_hash`, `role_id`, `role`, `status`, `permissions`, `last_login_at`, `password_changed_at`, `email_verified_at`, `two_fa_enabled`, `two_fa_secret`, `failed_login_attempts`, `locked_until`, `created_by`, `created_at`, `updated_at`) VALUES
(3, 'Administrator', 'admin@example.com', '$2y$10$NAgIy5sodob4Z.21TLagXuSi7AX6DZBen2J.PI8nTDktP70bZekfa', 1, 'super_admin', 'active', NULL, '2026-12-31 08:30:42', '2026-11-15 10:44:08', NULL, 0, NULL, 0, NULL, NULL, '2026-03-02 00:00:00', '2026-12-31 08:30:42');

-- --------------------------------------------------------

--
-- Table structure for table `banners`
--

CREATE TABLE `banners` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `title` varchar(255) NOT NULL COMMENT 'Banner title/name',
  `description` text DEFAULT NULL COMMENT 'Banner description',
  `image_url` varchar(500) NOT NULL COMMENT 'Banner image URL',
  `mobile_image_url` varchar(500) DEFAULT NULL COMMENT 'Mobile-optimized image URL',
  `link_url` varchar(500) DEFAULT NULL COMMENT 'Click destination URL',
  `link_target` enum('_self','_blank') NOT NULL DEFAULT '_self' COMMENT 'Link target behavior',
  `position_order` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Display order (lower = first)',
  `status` enum('active','inactive') NOT NULL DEFAULT 'active' COMMENT 'Banner status',
  `location` enum('homepage_hero','homepage_secondary','category_page','event_page','login_page') NOT NULL DEFAULT 'homepage_hero',
  `event_date` date DEFAULT NULL COMMENT 'Event date for display purposes',
  `click_count` bigint(20) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Total clicks on banner',
  `impression_count` bigint(20) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Total impressions',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who created banner',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `price_tag` varchar(45) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Banner and promotional content management';

--
-- Dumping data for table `banners`
--

INSERT INTO `banners` (`id`, `title`, `description`, `image_url`, `mobile_image_url`, `link_url`, `link_target`, `position_order`, `status`, `location`, `event_date`, `click_count`, `impression_count`, `created_by`, `created_at`, `updated_at`, `price_tag`) VALUES
(7, 'Wimbledon 2027', 'Live from the All England Club', 'https://api.rondosportstickets.com/images/banners/wimbledon2026_6a3a7bc22ad81_1782217666.webp', 'https://api.rondosportstickets.com/images/banners/wimbledon2026_6a3a7bc22ad81_1782217666.webp', 'https://rondosportstickets.com/events?sport_type=tennis&tournament_id=42fa246dcf9244f5855abf84cd0f82a4_trn', '_self', 4, 'active', 'homepage_secondary', '2027-06-28', 0, 0, 3, '2025-10-21 07:39:29', '2026-09-28 07:58:26', NULL),
(8, 'Australian Open Tennis 2027', 'The first grand slam of 2027', 'https://api.rondosportstickets.com/images/banners/Tennis_Aus_Open_Night_Session_6a104ec55aa7b_1779453637.jpg', 'https://api.rondosportstickets.com/images/banners/Tennis_Aus_Open_Night_Session_6a104ec55aa7b_1779453637.jpg', 'https://rondosportstickets.com/events?sport_type=tennis&tournament_id=ad29b6b92fe34780af6cb550907483c8_trn', '_blank', 2, 'active', 'homepage_secondary', '2027-01-17', 0, 0, 3, '2025-10-21 07:40:39', '2026-09-28 08:02:57', NULL),
(9, 'Premier League Football', 'Tickets for 2026/27 on sale now!', 'https://api.rondosportstickets.com/images/banners/Emirates_6aba1b9f5c311_1790581663.jpg', 'https://api.rondosportstickets.com/images/banners/Emirates_6aba1b9f5c311_1790581663_mobile.webp', 'https://rondosportstickets.com/teams?tournament_id=f341ae42f90a4e27a0e3f4e52015fb64_trn&sport_type=soccer&page=1&page_size=50&tkey=premier-league__gbr', '_self', 0, 'active', 'homepage_hero', NULL, 0, 0, 3, '2025-11-19 11:32:21', '2026-09-28 07:47:43', NULL),
(10, 'Formula One', 'Tickets Available Now', 'https://api.rondosportstickets.com/images/banners/prix_6a3a7841c5d44_1782216769.webp', 'https://api.rondosportstickets.com/images/banners/prix_6a3a7841c5d44_1782216769.webp', 'https://rondosportstickets.com/events?sport_type=formula1', '_self', 2, 'active', 'homepage_hero', NULL, 0, 0, 3, '2025-11-19 11:33:55', '2026-09-28 07:46:49', NULL),
(11, 'Rugby World Cup', 'Tickets on sale now!', 'https://api.rondosportstickets.com/images/banners/am-football_6a3a78fd44964_1782216957.webp', 'https://api.rondosportstickets.com/images/banners/am-football_6a3a78fd44964_1782216957.webp', 'https://rondosportstickets.com/events?sport_type=rugby', '_self', 3, 'active', 'homepage_hero', NULL, 0, 0, 3, '2025-11-19 11:35:38', '2026-09-28 07:46:49', NULL),
(12, 'Grand Slam Tennis', 'Tickets to all four Grand Slams and much more', 'https://api.rondosportstickets.com/images/banners/tennis_6a3a79f513358_1782217205.webp', 'https://api.rondosportstickets.com/images/banners/tennis_6a3a79f513358_1782217205.webp', 'https://rondosportstickets.com/events?sport_type=tennis', '_self', 4, 'active', 'homepage_hero', NULL, 0, 0, 3, '2025-11-19 11:37:54', '2026-09-28 07:46:49', NULL),
(13, 'Ryder Cup 2027', 'Tickets to Adare Manor Coming Soon!', 'https://api.rondosportstickets.com/images/banners/trophy_6a3a7a7e701e9_1782217342.webp', 'https://api.rondosportstickets.com/images/banners/trophy_6a3a7a7e701e9_1782217342.webp', NULL, '_blank', 5, 'active', 'homepage_hero', NULL, 0, 0, 3, '2025-11-19 11:39:20', '2026-09-28 07:46:49', NULL),
(14, 'Cheltenham Festival 2027', '', 'https://api.rondosportstickets.com/images/banners/cheltenham_6a3a7cd36bc01_1782217939.webp', 'https://api.rondosportstickets.com/images/banners/cheltenham_6a3a7cd36bc01_1782217939.webp', 'https://rondosportstickets.com/events?sport_type=horseracing', '_self', 5, 'active', 'homepage_secondary', '2027-03-16', 0, 0, 3, '2025-12-11 12:06:49', '2026-06-23 12:32:19', NULL),
(15, 'The Las Vegas Grand Prix', 'See all the action from the Las Vegas street circuit', 'https://api.rondosportstickets.com/images/banners/brit-prix_6a3a7c04e90b1_1782217732.webp', 'https://api.rondosportstickets.com/images/banners/brit-prix_6a3a7c04e90b1_1782217732.webp', 'https://rondosportstickets.com/events/e7e14c11250c49728b08a6d44c270107_spp/tickets', '_self', 1, 'active', 'homepage_secondary', '2026-11-21', 0, 0, 3, '2025-12-11 12:14:45', '2026-09-28 07:57:59', NULL),
(16, 'US Open Golf 2027', 'Watch all the action live from Pebble Beach', 'https://api.rondosportstickets.com/images/banners/McIlroy_Golf_6aba1ef4b1653_1790582516.jpg', 'https://api.rondosportstickets.com/images/banners/McIlroy_Golf_6aba1ef4b1653_1790582516_mobile.webp', 'https://rondosportstickets.com/events?sport_type=golf&tournament_id=371f773d832c444ca9f53f1cefc4ab54_trn', '_self', 3, 'active', 'homepage_secondary', '2027-06-14', 0, 0, 3, '2025-12-12 03:45:40', '2026-09-28 08:02:42', NULL),
(17, 'Ireland vs South Africa', 'The Northern and Southern Hemisphere heavyweights clash in the Nations Championship', 'https://api.rondosportstickets.com/images/banners/france-sa_6a3a7c45de63f_1782217797.webp', 'https://api.rondosportstickets.com/images/banners/france-sa_6a3a7c45de63f_1782217797.webp', 'https://rondosportstickets.com/events/da77f5bab66c4ceaad2d088041930620_spp/tickets', '_self', 0, 'active', 'homepage_secondary', '2026-11-21', 0, 0, 3, '2025-12-12 07:32:43', '2026-11-11 13:03:24', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `blogs`
--

CREATE TABLE `blogs` (
  `id` int(11) NOT NULL,
  `title` varchar(500) NOT NULL,
  `slug` varchar(500) NOT NULL,
  `featured_image` varchar(1000) DEFAULT NULL,
  `excerpt` text DEFAULT NULL,
  `content` longtext DEFAULT NULL,
  `category_id` int(11) DEFAULT NULL,
  `publish_date` datetime DEFAULT NULL,
  `status` enum('draft','published') NOT NULL DEFAULT 'draft',
  `seo_title` varchar(255) DEFAULT NULL,
  `meta_description` text DEFAULT NULL,
  `meta_keywords` varchar(500) DEFAULT NULL,
  `og_title` varchar(255) DEFAULT NULL,
  `og_description` text DEFAULT NULL,
  `og_image` varchar(1000) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `blogs`
--

INSERT INTO `blogs` (`id`, `title`, `slug`, `featured_image`, `excerpt`, `content`, `category_id`, `publish_date`, `status`, `seo_title`, `meta_description`, `meta_keywords`, `og_title`, `og_description`, `og_image`, `created_at`, `updated_at`) VALUES
(11, 'Eat Well, Watch Football', 'eat-well-watch-football', 'https://api.rondosportstickets.com/images/blog/blog-11-1781762085.jpg', NULL, '<p><strong>Eat Well, Watch Football: Europe\'s Best Cities for the Sports-Mad Foodie</strong></p><p>Most people plan a trip around one thing — a match, a restaurant, a city they\'ve always wanted to see. The best trips are the ones where all three overlap. Europe is uniquely well-placed to deliver this, with a continent full of cities where the football is genuine and the food is extraordinary.</p><p>These aren\'t your usual suspects. You\'ve heard about the football in Madrid, Rome, and Manchester. But the cities below offer something rarer: a world-class food culture running alongside football that means just as much to the locals — where the stadium and the restaurant table are both essential stops on the same trip.</p><hr><p><strong>1. San Sebastián, Spain — Pintxo Heaven and La Real</strong></p><p><strong>The foodie credentials:</strong> San Sebastián — or Donostia, as it\'s known in Basque — is one of the most extraordinary culinary destinations on the planet. It has more Michelin stars per capita than anywhere in the world outside of Kyoto. But the real magic isn\'t in the fine dining. It\'s in the pintxos bars of the Parte Vieja, the old town, where every counter groans under the weight of bite-sized masterpieces: anchovies draped over crusty bread, seared foie gras on tiny toasts, tortilla de patatas perfected over decades of daily practice.</p><p>The tradition here is the <em>txikiteo</em> — a pintxos crawl through the bars of the old town, moving from one to the next, picking up a glass of local <em>txakoli</em> (a dry, slightly sparkling Basque white wine) or cider at each stop. It is one of the great evening rituals in European food culture, completely unpretentious and absurdly enjoyable.</p><p><strong>The football:</strong> Real Sociedad play at the Reale Arena, a sleek 39,000-seat stadium that has become one of the most respected mid-sized grounds in European football. La Real have been a regular fixture in European competition in recent seasons, drawing on a proud Basque identity and a fierce local fanbase. The pre-match ritual suits the city perfectly: fans gather in the bars of the Gros neighbourhood near the ground for one last round of pintxos before kick-off.</p><p><strong>Why this combination works:</strong> San Sebastián is compact enough that the old town, the beach, the restaurants, and the stadium are all within easy reach of each other. Come for the food, stay for the football — or vice versa. Either way, this city earns its place at the very top of this list.</p><hr><p><strong>2. Naples, Italy — Pizza, Passion, and the Ghost of Maradona</strong></p><p><strong>The foodie credentials:</strong> Naples invented pizza. That sentence alone should be enough, but the city\'s food culture runs considerably deeper than its most famous export. Neapolitan pizza — charred, chewy, made with San Marzano tomatoes and fior di latte — bears almost no resemblance to what the rest of the world has been eating in its name. Go to Da Michele or Sorbillo on Via dei Tribunali and understand what the original looks like.</p><p>Beyond pizza, Naples does street food better than almost anywhere in Europe. <em>Pizza fritta</em> — deep-fried dough stuffed with ricotta and salami — has been feeding Neapolitans since the post-war years when wood-fired ovens were a luxury. <em>Cuoppo</em>, a paper cone filled with fried seafood, is the city\'s answer to fish and chips. Spaghetti alle vongole, made with clams pulled from the bay, is served with a simplicity that makes you wonder why anyone ever complicated the recipe.</p><p><strong>The football:</strong> SSC Napoli play at the Stadio Diego Armando Maradona — named, with appropriate reverence, after the player who gave this city its two greatest footballing moments in the 1980s. The ground holds just over 54,000 and when it\'s full, the atmosphere is unlike anything else in Italian football. The University of Naples once recorded that the noise from a full stadium produced seismic readings resembling a minor earthquake. On a big European night, you\'ll believe it.</p><p>Napoli are Champions League regulars and genuine Serie A contenders. The connection between the city and its club is one of the deepest in European football — this is a place where the result of the game genuinely determines the mood of the entire city for days.</p><p><strong>Why this combination works:</strong> Naples is raw, chaotic, overwhelming, and completely thrilling — and the food and football both reflect that energy. This is not a city for those who want a polished experience. It\'s for those who want a real one.</p><hr><p><strong>3. Lyon, France — The Stomach of France and Seven League Titles</strong></p><p><strong>The foodie credentials:</strong> Paul Bocuse, the titan of French cuisine who spent decades at the pinnacle of the culinary world, called Lyon the gastronomic capital of France. Given that France considers itself the gastronomic capital of the world, that is a statement worth taking seriously.</p><p>The heart of Lyon\'s food culture is the <em>bouchon</em> — a traditional Lyonnaise restaurant serving the kind of cooking that fed the city\'s silk workers for centuries. Think quenelles de brochet (pike dumplings in cream sauce), andouillette (a polarising but deeply authentic sausage), cervelle de canut (a herbed fresh cheese), and tablier de sapeur (fried tripe, which sounds alarming and tastes magnificent). The bouchons are not glamorous. They have red and white checked tablecloths, carafes of Beaujolais, and a conviviality that makes an evening feel like being let in on a local secret.</p><p>Beyond the bouchons, Lyon has 14 Michelin-starred restaurants, a covered market hall — Les Halles Paul Bocuse — that is one of the finest food markets in Europe, and a river-flanked old town that is a UNESCO World Heritage Site. It is one of the most underrated cities on the continent for the serious food traveller.</p><p><strong>The football:</strong> Olympique Lyonnais — known simply as OL — dominated French football for a decade, winning seven consecutive Ligue 1 titles between 2002 and 2008. Their modern home, the Groupama Stadium in Décines-Charpieu, is a sleek 59,000-seat arena widely praised for its atmosphere and facilities. OL have been a fixture in European football for much of the past two decades, giving visiting fans the chance to see a genuine continental club in a top-class setting.</p><p><strong>Why this combination works:</strong> Lyon is the kind of city where you eat magnificently at lunch, sleep briefly, and then do it again at dinner. Fitting a football match into that schedule feels entirely natural — the city moves at a pace that accommodates both pleasures without rushing either.</p><hr><p><strong>4. Lisbon, Portugal — Pastéis, Bacalhau, and the Eagles vs the Lions</strong></p><p><strong>The foodie credentials:</strong> Lisbon has quietly become one of the best-value food capitals in Europe, and the secret is getting out. The city\'s cuisine is built on honest, brilliant ingredients handled with generations of technique: <em>bacalhau</em> (salt cod) prepared in what locals claim are 365 different ways, <em>bifanas</em> (pork sandwiches) eaten standing at a counter for €2.50, grilled sardines served in summer with nothing more than bread and a glass of wine, and the incomparable <em>pastel de nata</em> — a custard tart with a caramelised surface and a shattering pastry shell that the monks of Belém invented in the early 19th century and that the world has been failing to replicate ever since.</p><p>Lisbon also does upscale seafood exceptionally well. Ramiro, the city\'s most famous marisqueira (seafood restaurant), has been piling plates of percebes (barnacles), amêijoas (clams), and tiger prawns since 1956. A meal there is an event.</p><p>The city ranked in the top ten of Time Out\'s 2026 global food city rankings, and the combination of extraordinary quality and relative affordability makes it one of the best destinations in Europe for a food-focused trip.</p><p><strong>The football:</strong> Lisbon gives you a choice that almost no other city can: two of Europe\'s most storied clubs, Benfica and Sporting CP, based across the city from each other. Benfica\'s Estádio da Luz — the Stadium of Light — holds over 64,000 and has hosted two Champions League finals. Sporting\'s Estádio José Alvalade is a magnificent modern bowl that generates an atmosphere to match. Both clubs have fervent, knowledgeable fanbases and are regular participants in European competition.</p><p>The Lisbon derby, when the two clubs meet, is one of the great occasions in Portuguese football. But even a routine league match at either ground is a genuinely memorable experience.</p><p><strong>Why this combination works:</strong> Lisbon is a city that seduces you slowly. The hills, the trams, the fado drifting from a bar at midnight — and then the food, which keeps pulling you back. A match at the Luz or at Alvalade slots into that rhythm perfectly.</p><hr><p><strong>5. Bologna, Italy — La Grassa and the Oldest Club in Italian Football</strong></p><p><strong>The foodie credentials:</strong> Bologna\'s nickname is <em>La Grassa</em> — \"The Fat One\" — and the city wears it as a badge of honour. This is the city that gave the world tagliatelle al ragù (the real bolognese, made with slow-cooked meat and no spaghetti in sight), tortellini in brodo (the famous pasta parcels served in a clear broth so good it should require a licence), lasagne verde, mortadella, and prosciutto di Modena. The surrounding region of Emilia-Romagna also produces Parmigiano-Reggiano and Aceto Balsamico Tradizionale — two of the greatest ingredients in the history of cooking.</p><p>What makes Bologna special for the food traveller is that the quality is not concentrated in a few expensive restaurants. It\'s everywhere. The city has a large student population and a culture of eating well without pretension, which means you can eat extraordinarily in a trattoria for €15. Mass tourism has largely bypassed Bologna in favour of Florence and Venice, and the city\'s food is better for it — more authentic, more consistent, and significantly cheaper.</p><p><strong>The football:</strong> Bologna FC are one of Italian football\'s oldest and most traditional clubs, founded in 1909. They have spent much of the last two seasons competing in European football for the first time in decades, a renaissance that has reignited a proud and passionate fanbase. The Stadio Renato Dall\'Ara, sitting in the shadow of the Apennines at the edge of the old town, is one of Italian football\'s most characterful grounds — pre-war architecture, a devoted local support, and an atmosphere rooted in the city rather than the global football machine.</p><p><strong>Why this combination works:</strong> Bologna is a city of pure pleasure, with food culture so deeply embedded that eating well isn\'t something you have to seek out — it simply happens. Add a match at Dall\'Ara to a long weekend here and you have one of the most genuinely satisfying sports travel experiences in Europe.</p><hr><p><strong>The Takeaway</strong></p><p>The best football travel experiences are the ones where the sport is part of a richer picture — where you\'re not just flying in for kick-off and flying home at full time, but inhabiting a city, eating the way the locals eat, and letting the football add another dimension to the whole thing.</p><p>All five cities on this list do that brilliantly. The food is central to who they are. The football matters enormously to the people who live there. And both experiences are far better when you combine them.</p><p><em>At Rondo Sports Tickets, we can take care of the match. The pintxos crawl is on you.</em></p>', 2, '2026-06-18 02:46:00', 'published', NULL, NULL, NULL, NULL, NULL, NULL, '2026-06-18 05:54:43', '2026-06-18 05:55:02');

-- --------------------------------------------------------

--
-- Table structure for table `blog_categories`
--

CREATE TABLE `blog_categories` (
  `id` int(11) NOT NULL,
  `name` varchar(255) NOT NULL,
  `slug` varchar(255) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `blog_categories`
--

INSERT INTO `blog_categories` (`id`, `name`, `slug`, `created_at`, `updated_at`) VALUES
(1, 'Sports News', 'sports-news', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(2, 'Travel Tips', 'travel-tips', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(3, 'Match Previews', 'match-previews', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(4, 'Ticket Guides', 'ticket-guides', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(5, 'Hospitality', 'hospitality', '2026-06-08 07:17:04', '2026-06-08 07:17:04');

-- --------------------------------------------------------

--
-- Table structure for table `blog_tags`
--

CREATE TABLE `blog_tags` (
  `id` int(11) NOT NULL,
  `name` varchar(255) NOT NULL,
  `slug` varchar(255) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `blog_tags`
--

INSERT INTO `blog_tags` (`id`, `name`, `slug`, `created_at`, `updated_at`) VALUES
(1, 'Football', 'football', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(2, 'Formula 1', 'formula-1', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(3, 'Tennis', 'tennis', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(4, 'Rugby', 'rugby', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(5, 'Champions League', 'champions-league', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(6, 'Travel', 'travel', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(7, 'VIP', 'vip', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(8, 'Hospitality', 'hospitality', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(9, 'Tickets', 'tickets', '2026-06-08 07:17:04', '2026-06-08 07:17:04'),
(10, 'Guide', 'guide', '2026-06-08 07:17:04', '2026-06-08 07:17:04');

-- --------------------------------------------------------

--
-- Table structure for table `blog_tag_map`
--

CREATE TABLE `blog_tag_map` (
  `blog_id` int(11) NOT NULL,
  `tag_id` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `blog_tag_map`
--

INSERT INTO `blog_tag_map` (`blog_id`, `tag_id`) VALUES
(11, 1),
(11, 5),
(11, 6),
(11, 9);

-- --------------------------------------------------------

--
-- Table structure for table `bookings`
--

CREATE TABLE `bookings` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_reference` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Human-readable booking reference',
  `api_booking_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'XS2Event API booking ID - links local booking to XS2Event system',
  `api_reservation_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'External API reservation ID',
  `customer_user_id` bigint(20) UNSIGNED NOT NULL COMMENT 'Reference to customer',
  `event_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Name of the event',
  `event_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'External API event ID',
  `event_date` datetime NOT NULL COMMENT 'Date and time of the event',
  `venue_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Venue name',
  `venue_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'External API venue ID',
  `sport_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Type of sport',
  `tournament_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Tournament name if applicable',
  `total_amount` decimal(12,2) UNSIGNED NOT NULL COMMENT 'Total booking amount',
  `hospitality_total` decimal(10,2) NOT NULL DEFAULT 0.00 COMMENT 'Total hospitality charges (USD)',
  `currency` varchar(3) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'USD' COMMENT 'Currency code',
  `payment_method` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Payment method used',
  `payment_reference` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Payment system reference',
  `stripe_session_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `payment_intent_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `commission_amount` decimal(10,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Commission earned',
  `status` enum('pending','confirmed','cancelled','refunded','expired') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending' COMMENT 'Booking status',
  `cancellation_status` enum('none','requested','approved','declined','cancelled') NOT NULL DEFAULT 'none' COMMENT 'Cancellation status of the booking',
  `cancellation_date` datetime DEFAULT NULL COMMENT 'Date when the booking was cancelled',
  `payment_status` enum('pending','completed','failed','refunded','partially_refunded') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending' COMMENT 'Payment status',
  `ticket_count` int(10) UNSIGNED NOT NULL COMMENT 'Number of tickets in booking',
  `seat_info` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Seat numbers and section information',
  `ticket_info` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Detailed ticket information from API',
  `category_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Ticket category',
  `booking_date` timestamp NOT NULL DEFAULT current_timestamp() COMMENT 'When booking was created',
  `confirmed_at` timestamp NULL DEFAULT NULL COMMENT 'When booking was confirmed',
  `cancelled_at` timestamp NULL DEFAULT NULL COMMENT 'When booking was cancelled',
  `event_start_time` timestamp NULL DEFAULT NULL COMMENT 'Event start time for filtering',
  `api_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Full API response data for reference',
  `customer_notes` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Customer-provided notes',
  `admin_notes` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Internal admin notes',
  `source` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'website' COMMENT 'Booking source (website, mobile, api)',
  `last_sync_at` timestamp NULL DEFAULT NULL COMMENT 'Last API synchronization',
  `modified_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Last admin to modify',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `xs2event_booking_status` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'XS2Event booking status (e.g., confirmed, cancelled, pending)',
  `xs2event_logistic_status` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'XS2Event logistic status (e.g., allocated, printed, sent)',
  `xs2event_distribution_channel` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Distribution channel from XS2Event (e.g., eticket, box_office)',
  `xs2event_booking_code` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'XS2Event booking code for reference',
  `xs2event_response_data` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Full JSON response from XS2Event API for debugging',
  `xs2event_synced_at` datetime DEFAULT NULL COMMENT 'Last successful sync with XS2Event',
  `xs2event_sync_attempts` int(11) DEFAULT 0 COMMENT 'Number of sync attempts made',
  `xs2event_last_error` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Last error message from XS2Event sync',
  `eticket_status` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'pending' COMMENT 'E-ticket status: pending, processing, available, failed, expired',
  `eticket_available_date` datetime DEFAULT NULL COMMENT 'Date when e-tickets became available for download',
  `eticket_urls` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'JSON array of individual e-ticket download URLs from XS2Event',
  `zip_download_url` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'URL for downloading all tickets as ZIP file',
  `ticket_sha_checksums` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'JSON array of SHA checksums for ticket verification',
  `last_download_attempt` datetime DEFAULT NULL COMMENT 'Last time customer attempted to download tickets',
  `download_count` int(11) DEFAULT 0 COMMENT 'Number of times tickets have been downloaded',
  `first_downloaded_at` datetime DEFAULT NULL COMMENT 'Timestamp of first successful ticket download',
  `ticket_expiry_date` datetime DEFAULT NULL COMMENT 'Expiry date for e-ticket downloads (if applicable)',
  `download_error_message` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Last error message during ticket download attempt',
  `stripe_payment_method_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Stripe payment method ID (pm_xxx)',
  `stripe_customer_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Stripe customer ID (cus_xxx)',
  `stripe_charge_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Stripe charge ID (ch_xxx)',
  `payment_gateway_response` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Full JSON response from Stripe for debugging',
  `payment_gateway_fee` decimal(10,2) DEFAULT NULL COMMENT 'Payment gateway processing fee',
  `payment_completed_at` datetime DEFAULT NULL COMMENT 'Exact timestamp when payment was completed',
  `refund_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Stripe refund ID if refunded (re_xxx)',
  `refund_amount` decimal(10,2) DEFAULT NULL COMMENT 'Amount refunded',
  `refund_reason` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Reason for refund',
  `refunded_at` datetime DEFAULT NULL COMMENT 'Timestamp of refund',
  `order_key` varchar(64) DEFAULT NULL COMMENT 'Stable checkout idempotency key',
  `amount_minor_units` bigint(20) DEFAULT NULL COMMENT 'Immutable server-calculated amount in minor units',
  `reservation_status` varchar(32) NOT NULL DEFAULT 'not_created',
  `reservation_valid_until` datetime DEFAULT NULL,
  `reservation_response` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`reservation_response`)),
  `customer_payment_status` varchar(32) NOT NULL DEFAULT 'not_started',
  `supplier_booking_status` varchar(32) NOT NULL DEFAULT 'not_started',
  `ticket_fulfillment_status` varchar(32) NOT NULL DEFAULT 'pending',
  `manual_review_reason` varchar(255) DEFAULT NULL,
  `next_retry_at` datetime DEFAULT NULL,
  `refund_status` varchar(32) DEFAULT NULL,
  `refund_initiated_at` datetime DEFAULT NULL,
  `refund_completed_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `booking_attempts`
--

CREATE TABLE `booking_attempts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `operation` varchar(32) NOT NULL,
  `attempt_number` int(10) UNSIGNED NOT NULL DEFAULT 1,
  `correlation_id` varchar(64) NOT NULL,
  `started_at` datetime NOT NULL,
  `finished_at` datetime DEFAULT NULL,
  `http_status` int(11) DEFAULT NULL,
  `provider_object_ids` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`provider_object_ids`)),
  `outcome_classification` varchar(32) NOT NULL DEFAULT 'unknown',
  `retryable` tinyint(1) NOT NULL DEFAULT 0,
  `sanitized_error` varchar(500) DEFAULT NULL,
  `redacted_request_metadata` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`redacted_request_metadata`)),
  `redacted_response_metadata` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`redacted_response_metadata`)),
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `booking_cancellation_requests`
--

CREATE TABLE `booking_cancellation_requests` (
  `id` bigint(20) UNSIGNED NOT NULL COMMENT 'Unique identifier for the cancellation request',
  `booking_id` bigint(20) UNSIGNED NOT NULL COMMENT 'Reference to the booking being cancelled',
  `customer_user_id` bigint(20) UNSIGNED NOT NULL COMMENT 'Reference to the customer who requested cancellation',
  `request_date` datetime NOT NULL DEFAULT current_timestamp() COMMENT 'When the cancellation was requested',
  `cancellation_reason` text NOT NULL COMMENT 'Reason for cancellation (required)',
  `customer_notes` text DEFAULT NULL COMMENT 'Additional notes from customer (optional)',
  `status` enum('pending','approved','declined','completed','cancelled') NOT NULL DEFAULT 'pending' COMMENT 'Current status of the cancellation request',
  `admin_user_id` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who reviewed/processed the request',
  `admin_notes` text DEFAULT NULL COMMENT 'Notes from admin regarding the decision',
  `reviewed_date` datetime DEFAULT NULL COMMENT 'When the request was reviewed by admin',
  `completed_date` datetime DEFAULT NULL COMMENT 'When the cancellation was fully completed',
  `refund_amount` decimal(10,2) DEFAULT NULL COMMENT 'Amount to be refunded to customer',
  `refund_status` enum('not_applicable','pending','processed','failed') DEFAULT 'not_applicable' COMMENT 'Status of the refund process',
  `refund_reference` varchar(255) DEFAULT NULL COMMENT 'Reference number for the refund transaction',
  `refund_date` datetime DEFAULT NULL COMMENT 'When the refund was processed',
  `created_at` datetime NOT NULL DEFAULT current_timestamp() COMMENT 'Record creation timestamp',
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp() COMMENT 'Record last update timestamp'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Stores customer cancellation requests for bookings';

-- --------------------------------------------------------

--
-- Table structure for table `booking_creation_attempts`
--

CREATE TABLE `booking_creation_attempts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `ip_hash` varchar(64) NOT NULL,
  `order_key` varchar(64) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `booking_creation_attempts`
--

INSERT INTO `booking_creation_attempts` (`id`, `ip_hash`, `order_key`, `created_at`) VALUES
(20, '12ca17b49af2289436f303e0166030a21e525d266e209267433801a8fd4071a0', 'ord_a9f029ff-c3ca-4574-8c88-4d3ede86a67e', '2026-12-31 14:05:22'),
(21, '12ca17b49af2289436f303e0166030a21e525d266e209267433801a8fd4071a0', 'ord_a9f029ff-c3ca-4574-8c88-4d3ede86a67e', '2026-12-31 14:05:25'),
(22, '12ca17b49af2289436f303e0166030a21e525d266e209267433801a8fd4071a0', 'ord_a9f029ff-c3ca-4574-8c88-4d3ede86a67e', '2026-12-31 14:05:27'),
(23, '12ca17b49af2289436f303e0166030a21e525d266e209267433801a8fd4071a0', 'ord_a9f029ff-c3ca-4574-8c88-4d3ede86a67e', '2026-12-31 14:05:34'),
(24, '12ca17b49af2289436f303e0166030a21e525d266e209267433801a8fd4071a0', 'ord_a9f029ff-c3ca-4574-8c88-4d3ede86a67e', '2026-12-31 14:05:43');

-- --------------------------------------------------------

--
-- Table structure for table `booking_hospitalities`
--

CREATE TABLE `booking_hospitalities` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL COMMENT 'Reference to the booking',
  `hospitality_id` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Reference to the hospitality service',
  `hospitality_name` varchar(255) NOT NULL COMMENT 'Name of hospitality (cached for history)',
  `price_usd` decimal(10,2) NOT NULL COMMENT 'Price at time of booking (USD)',
  `quantity` int(11) NOT NULL DEFAULT 1 COMMENT 'Quantity (usually matches ticket quantity)',
  `total_usd` decimal(10,2) NOT NULL COMMENT 'Total price (price_usd * quantity)',
  `ticket_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event ticket ID this hospitality was for',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Hospitality services booked with tickets';

-- --------------------------------------------------------

--
-- Table structure for table `booking_jobs`
--

CREATE TABLE `booking_jobs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `job_type` varchar(32) NOT NULL,
  `due_at` datetime NOT NULL,
  `reservation_deadline` datetime DEFAULT NULL,
  `attempt_count` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `status` varchar(32) NOT NULL DEFAULT 'queued',
  `lease_token` varchar(64) DEFAULT NULL,
  `lease_expires_at` datetime DEFAULT NULL,
  `dedupe_key` varchar(128) NOT NULL,
  `last_error` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `booking_status_history`
--

CREATE TABLE `booking_status_history` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `dimension` varchar(32) NOT NULL,
  `old_state` varchar(32) DEFAULT NULL,
  `new_state` varchar(32) NOT NULL,
  `source` varchar(32) NOT NULL,
  `reason` varchar(255) DEFAULT NULL,
  `correlation_id` varchar(64) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `booking_worker_heartbeat`
--

CREATE TABLE `booking_worker_heartbeat` (
  `worker_name` varchar(64) NOT NULL,
  `last_heartbeat_at` datetime NOT NULL,
  `batch_size` int(10) UNSIGNED NOT NULL DEFAULT 10,
  `result` varchar(255) NOT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `booking_worker_heartbeat`
--

INSERT INTO `booking_worker_heartbeat` (`worker_name`, `last_heartbeat_at`, `batch_size`, `result`, `updated_at`) VALUES
('booking-reliability-worker', '2026-12-05 12:05:40', 10, 'success', '2026-12-05 16:35:40');

-- --------------------------------------------------------

--
-- Table structure for table `cms_pages`
--

CREATE TABLE `cms_pages` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `page_key` varchar(100) NOT NULL COMMENT 'Unique identifier for the page',
  `title` varchar(255) NOT NULL COMMENT 'Page title',
  `slug` varchar(255) NOT NULL COMMENT 'URL-friendly page identifier',
  `content` longtext NOT NULL COMMENT 'Page content (HTML/Markdown)',
  `excerpt` text DEFAULT NULL COMMENT 'Short description/summary',
  `status` enum('draft','published','archived') NOT NULL DEFAULT 'draft' COMMENT 'Publication status',
  `meta_title` varchar(255) DEFAULT NULL COMMENT 'SEO meta title',
  `meta_description` text DEFAULT NULL COMMENT 'SEO meta description',
  `meta_keywords` varchar(500) DEFAULT NULL COMMENT 'SEO keywords',
  `content_type` enum('html','markdown','rich_text') NOT NULL DEFAULT 'rich_text' COMMENT 'Content format type',
  `template` varchar(100) NOT NULL DEFAULT 'default' COMMENT 'Page template to use',
  `featured_image` varchar(500) DEFAULT NULL COMMENT 'Featured image URL',
  `published_at` timestamp NULL DEFAULT NULL COMMENT 'Publication date',
  `scheduled_publish_at` timestamp NULL DEFAULT NULL COMMENT 'Scheduled publication time',
  `last_edited_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Last admin to edit',
  `view_count` bigint(20) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Page view counter',
  `last_viewed_at` timestamp NULL DEFAULT NULL COMMENT 'Last time page was viewed',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `image_url` varchar(500) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Content management system for website pages';

--
-- Dumping data for table `cms_pages`
--

INSERT INTO `cms_pages` (`id`, `page_key`, `title`, `slug`, `content`, `excerpt`, `status`, `meta_title`, `meta_description`, `meta_keywords`, `content_type`, `template`, `featured_image`, `published_at`, `scheduled_publish_at`, `last_edited_by`, `view_count`, `last_viewed_at`, `created_at`, `updated_at`, `image_url`) VALUES
(1, 'terms', 'Terms and Conditions', 'terms-conditions', '<h1>Terms and Conditions</h1>\r\n\r\n<h2>Definitions</h2>\r\n<ul>\r\n    <li><strong>General Conditions:</strong> these General Conditions of Rondo Sports Travel (Rondo).</li>\r\n    <li><strong>Event:</strong> the organised national and international event(s), including sporting, recreational, musical, and cultural events, for which Rondo sells Tickets.</li>\r\n    <li><strong>Visitor:</strong> visitor to the Event, whether or not the Buyer.</li>\r\n    <li><strong>Services:</strong> services other than a Ticket, including accommodation, transport, catering and/or other leisure-related services.</li>\r\n    <li><strong>Buyer:</strong> the natural person or legal entity that purchases a Ticket.</li>\r\n    <li><strong>Organiser:</strong> the natural person or legal entity that organises or produces an Event and/or is responsible for the Event.</li>\r\n    <li><strong>Agreement:</strong> the agreement between Rondo and the Buyer, concerning aspects such as the purchase of the Tickets, Products or Services.</li>\r\n    <li><strong>Force Majeure:</strong> a non-attributable circumstance or failure to perform, as defined further in the section outlining Force Majeure events.</li>\r\n    <li><strong>Rondo Sports Travel:</strong> the private limited company incorporated under Ras al Khaimah law as Rondo Sports Tickets.</li>\r\n    <li><strong>Products:</strong> products, other than services, offered by Rondo.</li>\r\n    <li><strong>Ticket:</strong> an admission ticket for the Event.</li>\r\n    <li><strong>Website:</strong> Rondo&rsquo;s domain name website: <a href=\"https://www.rondosportstickets.com\" target=\"_blank\" rel=\"noopener noreferrer\">www.rondosportstickets.com</a> and domain names yet to be added.</li>\r\n</ul>\r\n\r\n<h2>Applicability</h2>\r\n<p>These General Conditions apply to all offers, orders, legal relationships and Agreements under which Rondo supplies Products or Services of any nature to the Buyer, even if these Products or Services are not described or further detailed in these General Conditions. The Buyer is also bound by (i) any specific conditions stipulated as being applicable to a Ticket and/or Event; (ii) other conditions of the Organiser and/or the Event (such as house rules); and (iii) any conditions of an Event venue (such as entry conditions, force majeure, and liability).</p>\r\n\r\n<h2>Agreement</h2>\r\n<p>Rondo is a reseller of Tickets. Rondo distributes Tickets, and/or offers and supplies Products and Services.</p>\r\n<p>The Agreement takes effect when a Ticket, Product or Service is ordered on the Website and Rondo has received the relevant payment from the Buyer. Each Agreement is entered into under the condition precedent of sufficient availability of the relevant Tickets, Products or Services.</p>\r\n<p>Unless agreed otherwise in writing, all offers, including advertisements and price lists on the Website, are non-binding and can thus be changed at any time.</p>\r\n<p>Before purchasing a Ticket, the Buyer should always verify they have ordered the correct Tickets, Products or Services.</p>\r\n<p>Rondo may limit the number of Tickets, Products or Services to be purchased. If Rondo specifically suspects that a limit is being circumvented, it may terminate all or part of the Agreement to prevent Tickets, Products or Services from being widely bought up and resold.</p>\r\n\r\n<h2>Pricing &amp; Payment</h2>\r\n<p>In some cases, the selling price of the Tickets exceeds the price stated on the Ticket because the selling price includes all costs.</p>\r\n<p>Rondo charges booking fees and/or transaction fees per Ticket, Product or Service. The Organiser determines the nominal price and the number of places available. Information about price and availability is provided without obligation and subject to change.</p>\r\n<p>The Buyer pays the price for Tickets, Products or Services currently stated on the Website. Rondo reserves the right to adjust the prices on its website at any time. The Buyer accepts and indemnifies Rondo against the possibility of the price for the Ticket, Products or Services being reduced. Payment is made in the manner specified on the Website.</p>\r\n<p>If the Buyer fails to pay the amounts due on time, they will owe statutory interest on the outstanding amount, with no need for a reminder or notice of default. If the Buyer still fails to pay the amount owed, Rondo will hand over the claim to an external party, in which case, the Buyer must, in addition to the total amount due, reimburse all judicial and extrajudicial costs, including costs calculated by external experts plus the costs established in court.</p>\r\n\r\n<h2>Delivery</h2>\r\n<p>Tickets, Products and correspondence will be sent to the email or postal address that the Buyer provides through the Website.</p>\r\n<p>Unless expressly agreed otherwise, the delivery times specified by Rondo will never be regarded as strict deadlines. If delivery is late, Rondo must be given a written notice of default. Rondo must deliver the Tickets for an Event before that Event.</p>\r\n\r\n<h2>Personalisation</h2>\r\n<p>In some cases, the name on the Ticket is not relevant for admission to the Event and if the Ticket is resold, the name on it will not match the Buyer&rsquo;s name.</p>\r\n<p>But in some cases, Tickets might have to be personalised, for example if entry to the Event is possible only if the details on the Ticket match the details on a valid ID. This can involve the Buyer having to provide names and other details to Rondo or the Organiser when or after ordering the Tickets. The Buyer is responsible for entering the information correctly. In some cases, the Visitor&rsquo;s details can be changed afterwards for a fee. Rondo is not responsible for the consequential or other damage resulting from being refused admission to an Event if the Buyer provides incorrect information or if the user of a Ticket cannot identify themselves.</p>\r\n\r\n<h2>Cancelled or Postponed Events</h2>\r\n<p>Rondo will endeavour to give the Buyer due notice if an Event is cancelled or postponed, and simultaneously provide the new date, time and location of the postponed Event to the extent those details are known. Rondo advises the Buyer and Visitors to check for themselves whether an Event has been cancelled or postponed and whether a new date has been set.</p>\r\n<p>If Events are cancelled or postponed because of Force Majeure (as further explained in the Force Majeure section), the Buyer may terminate the Agreement and will be entitled to a refund of the purchase price they have paid including delivery costs. In that case, Rondo may propose the Buyer accepts a voucher or coupon of the same value instead of a refund of the purchase price (including delivery costs).</p>\r\n\r\n<h2>Liability</h2>\r\n<p>Rondo is not liable to the Buyer and Visitor for any direct or indirect damage, including consequential damage, if the delivery of the Tickets, Products and Services fails because of providing an incorrect email address or delivery address, or if the Ticket is invalid because of a printing error by the Buyer. Rondo will never be liable for a higher amount than the Buyer has paid for the Tickets, Products or Services. Rondo cannot be regarded as the Event Organiser and has no influence over the quality and content of the Event and the procedures in or around the Event venue. Rondo therefore is not responsible, gives no guarantees in respect of the Event, and cannot accept any liability on this basis.</p>\r\n<p>If the Buyer chooses to receive Tickets and Services electronically, the risk of loss, theft or misuse of the Ticket and Services passes to the Buyer as soon as they receive the Tickets and Services.</p>\r\n<p>Rondo&rsquo;s liability for an attributable failure to perform an Agreement only ever arises if the Buyer gives Rondo an immediate and proper notice of default in writing, stipulating a reasonable period in which to remedy the failure, and Rondo continues to fail attributably to comply with its obligations even after that period. The notice of default must contain as complete and detailed a description of the failure as possible, so that Rondo can respond appropriately.</p>\r\n<p>The Buyer indemnifies Rondo against all third-party claims relating to the Buyer&rsquo;s failure to comply or comply adequately with any obligation towards Rondo, whether or not arising from the General Conditions.</p>\r\n<p>Rondo accepts no liability whatsoever for Tickets, Products and Services that the Buyer obtains from third parties. Rondo also cannot guarantee their authenticity.</p>\r\n\r\n<h2>Force Majeure</h2>\r\n<p>Force Majeure means any circumstance and failure to perform that cannot be attributed to Rondo because it is neither its fault nor is it accountable by law, a legal act, or according to generally accepted standards. Force Majeure includes illness among staff, strikes, defective machinery, lack of raw materials, an epidemic or pandemic and obstructive government measures in that regard, computer viruses, business interruptions, a storm, fire, water damage, floods, war or the threat of war, riots, import and export restrictions, and roadblocks.</p>\r\n<p>Notwithstanding its other rights, Rondo may suspend executing the Buyer&rsquo;s order if Force Majeure occurs by notifying the Buyer in writing. Rondo will not have to pay any compensation unless this suspension would be unacceptable in the given circumstances according to standards of reasonableness and fairness.</p>\r\n\r\n<h2>Complaints Procedure</h2>\r\n<p>Rondo has a publicised complaints procedure on its website and handles all complaints in accordance with this procedure.</p>\r\n<p>The Buyer must submit any complaints about the performance of the Agreement to Rondo within a reasonable time of discovering the defects, fully and clearly describing those defects.</p>\r\n<p>Rondo will endeavour to answer submitted complaints within seven days from the date of receipt. If a complaint requires a foreseeably longer processing time, Rondo will respond within the seven-day period, acknowledging receipt and stating when the Buyer can expect a more detailed response.</p>\r\n\r\n<h2>Privacy</h2>\r\n<p>The Buyer is deemed to have taken note of Rondo&rsquo;s privacy statement, which can be consulted on the Website, and to agree to the processing of personal data as described in that statement.</p>', NULL, 'published', 'Terms & Conditions | Rondo Sports Tickets', 'Read the Terms and Conditions of Rondo Sports Tickets, covering ticket purchases, pricing, delivery, liability, force majeure and more.', NULL, 'rich_text', 'default', NULL, '2025-10-01 16:39:22', NULL, 3, 0, NULL, '2025-10-01 16:39:22', '2026-05-06 11:39:03', NULL),
(2, 'privacy', 'Privacy Policy', 'privacy-policy', '<h1>Privacy Policy</h1>\r\n<p class=\"effective-date\">Last Updated: June 2026</p>\r\n\r\n<p>Welcome to Rondo Sports Tickets (&ldquo;we&rdquo;, &ldquo;us&rdquo;, or &ldquo;our&rdquo;).\r\nWe value your privacy and are committed to protecting your personal information. This Privacy Policy describes how we collect, use, disclose, and protect your data when you visit our website and purchase sports tickets or related services (collectively, the &ldquo;Services&rdquo;).</p>\r\n\r\n<h2>1. Who We Are</h2>\r\n<p>Rondo Sports Tickets is registered in the Ras Al Khaimah Economic Zone (RAKEZ), United Arab Emirates.<br>\r\nOur registered address is:</p>\r\n<p>Compass Building, Al Shohada Road, AL Hamra Industrial Zone-FZ<br>\r\nRas Al Khaimah, UAE.<br>\r\nEmail: <a href=\"mailto:info@rondosportstickets.com\">info@rondosportstickets.com</a></p>\r\n<p>We are the controller of your personal data for the purposes of the UAE Personal Data Protection Law (Federal Decree-Law No. 45 of 2021).</p>\r\n\r\n<h2>2. Information We Collect</h2>\r\n<p>We collect personal information directly from you, automatically through your use of our website, and from third parties where necessary.</p>\r\n\r\n<h3>a) Information You Provide</h3>\r\n<p>We collect details you give us when you:</p>\r\n<ul>\r\n    <li>Register for an account</li>\r\n    <li>Purchase sports tickets</li>\r\n    <li>Subscribe to our newsletter or marketing updates</li>\r\n    <li>Contact our customer support</li>\r\n</ul>\r\n<p>This may include:</p>\r\n<ul>\r\n    <li>Name, phone number, and email address</li>\r\n    <li>Billing and delivery address</li>\r\n    <li>Payment details (processed securely through third-party payment providers; we do not store full card information)</li>\r\n    <li>Account login credentials</li>\r\n    <li>Any communications you send to us (emails, support chats, or messages)</li>\r\n</ul>\r\n\r\n<h3>b) Information We Collect Automatically</h3>\r\n<p>When you use our Site, we automatically collect:</p>\r\n<ul>\r\n    <li>Browser type and device information</li>\r\n    <li>IP address and general location</li>\r\n    <li>Website usage data (pages visited, time spent, click data)</li>\r\n    <li>Cookies and other tracking technologies</li>\r\n</ul>\r\n\r\n<h3>c) Information From Third Parties</h3>\r\n<p>We may receive limited information from:</p>\r\n<ul>\r\n    <li>Payment service providers (e.g. Stripe, Checkout.com, PayPal) to process transactions</li>\r\n    <li>Advertising platforms (e.g. Google Ads, Meta) for marketing and analytics</li>\r\n    <li>Event partners or ticket issuers to confirm availability and issue tickets</li>\r\n    <li>Logistics or courier partners for ticket delivery, if applicable</li>\r\n</ul>\r\n\r\n<h2>3. How We Use Your Information</h2>\r\n<p>We use your personal data to:</p>\r\n<ul>\r\n    <li>Process and manage your ticket orders and payments</li>\r\n    <li>Provide account access and manage your profile</li>\r\n    <li>Communicate with you regarding purchases, event updates, or customer support</li>\r\n    <li>Improve our website, Services, and customer experience</li>\r\n    <li>Send you marketing communications (if you&rsquo;ve consented)</li>\r\n    <li>Ensure compliance with legal and regulatory obligations</li>\r\n    <li>Detect and prevent fraud or unauthorized transactions</li>\r\n</ul>\r\n<p>We only process your information when we have a lawful basis:</p>\r\n<ul>\r\n    <li>To perform a contract (e.g., process your purchase)</li>\r\n    <li>To comply with legal obligations</li>\r\n    <li>For our legitimate business interests (e.g., security, analytics, direct marketing)</li>\r\n    <li>Based on your consent (e.g., for marketing communications or cookie tracking)</li>\r\n</ul>\r\n\r\n<h2>4. How We Share Your Information</h2>\r\n<p>We may share data only when necessary, and only with trusted partners:</p>\r\n<ul>\r\n    <li>Payment processors and banks (for secure payment handling)</li>\r\n    <li>Ticketing partners or event organizers (to issue or verify tickets)</li>\r\n    <li>Technology service providers (hosting, analytics, email, and marketing tools)</li>\r\n    <li>Professional and legal advisors (for compliance purposes)</li>\r\n    <li>Regulatory authorities (where required by UAE law or to respond to legal requests)</li>\r\n</ul>\r\n<p>We do not sell your personal data.</p>\r\n\r\n<h2>5. International Data Transfers</h2>\r\n<p>Some of our service providers may be located outside the UAE (e.g. in the EU, UK, or US).\r\nWhen data is transferred internationally, we ensure it is protected through:</p>\r\n<ul>\r\n    <li>Contractual data protection clauses</li>\r\n    <li>Verified adequacy or appropriate safeguards consistent with UAE PDPL</li>\r\n</ul>\r\n\r\n<h2>6. Data Security</h2>\r\n<p>We implement strong security measures to protect your personal data, including:</p>\r\n<ul>\r\n    <li>SSL/HTTPS encryption on our website</li>\r\n    <li>Secure, PCI-DSS compliant payment gateways</li>\r\n    <li>Access controls and password protection</li>\r\n    <li>Regular system and security reviews</li>\r\n</ul>\r\n<p>While we take all reasonable precautions, no system is completely immune from cyber risks.</p>\r\n\r\n<h2>7. Data Retention</h2>\r\n<p>We keep personal data only as long as necessary to:</p>\r\n<ul>\r\n    <li>Complete your purchases and provide customer service</li>\r\n    <li>Meet legal, tax, or accounting obligations</li>\r\n    <li>Resolve disputes or enforce agreements</li>\r\n</ul>\r\n<p>When no longer needed, we securely delete or anonymize your data.</p>\r\n\r\n<h2>8. Your Rights</h2>\r\n<p>Under the UAE PDPL, you have certain rights with respect to your personal data, including:</p>\r\n<ul>\r\n    <li><strong>Access:</strong> request a copy of your personal information we hold</li>\r\n    <li><strong>Correction:</strong> request correction or completion of inaccurate data</li>\r\n    <li><strong>Erasure:</strong> ask us to delete your personal information when no longer needed</li>\r\n    <li><strong>Restriction:</strong> limit how we process your information</li>\r\n    <li><strong>Objection:</strong> object to processing based on legitimate interests</li>\r\n    <li><strong>Withdrawal of Consent:</strong> withdraw consent for marketing or optional processing</li>\r\n</ul>\r\n<p>To exercise these rights, contact us at <a href=\"mailto:info@rondosportstickets.com\">info@rondosportstickets.com</a>.<br>\r\nWe may verify your identity before fulfilling your request.</p>\r\n\r\n<h2>9. Marketing Preferences</h2>\r\n<p>We may send you promotions or updates about upcoming sports events or ticket offers.\r\nYou can opt out at any time via an &ldquo;unsubscribe&rdquo; link in our emails or by contacting us directly.</p>\r\n\r\n<h2>10. Children&rsquo;s Privacy</h2>\r\n<p>Our website and services are intended for users aged 18 and above. We do not knowingly collect personal information from minors. If you believe we may have collected information from a child, please contact us and we will delete it promptly.</p>\r\n\r\n<h2>11. Updates to This Policy</h2>\r\n<p>We may update this Privacy Policy from time to time. The revised version will be posted on this page with an updated &ldquo;Last Updated&rdquo; date.\r\nWe encourage you to review this page periodically.</p>\r\n\r\n<h2>12. Contact Us</h2>\r\n<p>Rondo Sports Tickets<br>\r\nRas Al Khaimah Economic Zone (RAKEZ)<br>\r\nRas Al Khaimah, United Arab Emirates<br>\r\nEmail: <a href=\"mailto:info@rondosportstickets.com\">info@rondosportstickets.com</a></p>', NULL, 'published', 'Privacy Policy | Rondo Sports Tickets', 'Learn how Rondo Sports Tickets collects, uses, and protects your personal information under the UAE Personal Data Protection Law.', NULL, 'rich_text', 'default', NULL, '2025-10-01 16:39:22', NULL, NULL, 0, NULL, '2025-10-01 16:39:22', '2026-05-06 11:38:30', NULL),
(3, 'about', 'About Rondo Sports', 'about-us', '<p><em>There\'s a difference between watching sport and being there live.</em></p><p>The noise of the crowd as the stadium fills. The first glimpse of the players as they emerge through the tunnel. That feeling — you can\'t stream it, you can\'t recreate it. You have to be there.</p><p>From the MCG to Madison Square Garden, Twickenham to Turnberry, Newlands to the North Bank — trips to watch live sport with family, friends, and colleagues have given us some of the greatest moments of our lives. Memories we\'ll keep forever.</p><p>At Rondo, we\'re building a platform that brings as wide a range of sporting experiences to as many people as possible. Whether you need just the ticket or a fully bespoke package with travel and accommodation included, we\'re here to turn your bucket-list moment into a reality.</p><h2>Our Core Principles</h2><ul><li><p><strong>Authentic &amp; Official Tickets:</strong> Every ticket we sell is official, guaranteed authentic, and valid. We only source directly from event-approved suppliers. No risk, no worries.</p></li><li><p><strong>Bespoke Customer Service:</strong> No two trips are the same, and we get that. Whatever the event or the requirement, we\'ll help you build an experience tailored specifically to you. Try us.</p></li><li><p><strong>Real-Time Availability:</strong> See live ticket availability on our website and secure your spot instantly. No waiting, no uncertainty.</p></li></ul><p></p>', NULL, 'published', 'About Us | Rondo Sports - Your Premium Sports Ticket Experience', 'Learn about Rondo Sports - your trusted partner for authentic sports tickets, exceptional customer service, and unforgettable sporting experiences worldwide.', NULL, 'rich_text', 'default', NULL, '2025-10-01 16:39:22', NULL, 3, 0, NULL, '2025-10-01 16:39:22', '2026-06-17 13:27:48', 'https://api.rondosportstickets.com/images/pages/page-3-1781702868.jpg'),
(4, 'faq', 'FAQ - Frequently Asked Questions', 'faq', '<h1>Frequently Asked Questions</h1>\n<h2>General Questions</h2>\n<h3>1. What is this platform?</h3>\n<p>This is a comprehensive sports event management and ticketing platform that allows you to discover, book, and manage tickets for various sporting events.</p>\n<h3>2. How do I create an account?</h3>\n<p>You can create an account by clicking the \"Sign Up\" button on our homepage and following the registration process. You\'ll need to provide a valid email address and create a secure password.</p>\n<h3>3. Is my personal information secure?</h3>\n<p>Yes, we take data security seriously. All personal information is encrypted and stored securely according to industry standards. We never share your personal information with third parties without your consent.</p>\n<h2>Booking &amp; Tickets</h2>\n<h3>4. How do I book tickets?</h3>\n<p>Browse our events, select the event you\'re interested in, choose your preferred seats or ticket type, and proceed to checkout. You\'ll receive your e-tickets via email after successful payment.</p>\n<h3>5. Can I cancel or refund my tickets?</h3>\n<p>Refund policies vary by event. Most events allow cancellations up to 24-48 hours before the event start time. Please check the specific event\'s terms and conditions during booking.</p>\n<h3>6. What payment methods do you accept?</h3>\n<p>We accept all major credit cards (Visa, MasterCard, American Express), debit cards, and digital payment methods like PayPal and Apple Pay.</p>\n<h2>Technical Support</h2>\n<h3>7. I\'m having trouble accessing my account</h3>\n<p>If you\'re having login issues, try using the \"Forgot Password\" feature. If problems persist, please contact our support team at support@rondosportstickets.com.</p>\n<h3>8. The website isn\'t working properly</h3>\n<p>Try clearing your browser cache and cookies, or try using a different browser. If the issue continues, please report it to our technical team.</p>\n<h2>Contact Us</h2>\n<h3>9. How can I contact customer support?</h3>\n<p>You can reach our customer support team:</p>\n<ul>\n<li>Email: support@rondosportstickets.com</li>\n<li>Phone: +44 (0) 20 1234 5678</li>\n<li>Live Chat: Available 9 AM - 6 PM (Mon-Fri)</li>\n</ul>\n<h3>10. Didn\'t find your answer here?</h3>\n<p>If you have a question that\'s not covered in this FAQ, please don\'t hesitate to contact our support team. We\'re here to help!</p>', NULL, 'published', 'FAQ - Frequently Asked Questions | Rondo Sports', 'Find answers to the most frequently asked questions about our platform, booking process, account management, and more.', NULL, 'rich_text', 'default', NULL, '2026-01-28 12:28:27', NULL, 3, 0, NULL, '2025-10-21 00:41:56', '2026-01-28 11:53:34', NULL),
(5, 'how-we-work', 'How We Work', 'how-we-work', '<div class=\"hww-page\">\n  <header class=\"hww-intro\">\n    <p class=\"hww-kicker\">How we work</p>\n    <h1 class=\"hww-title\">Booking with Rondo</h1>\n    <p class=\"hww-subtitle\">Four simple steps, from choosing your event to taking your seat.</p>\n  </header>\n\n  <section class=\"hww-steps\" aria-label=\"Booking steps\">\n    <article class=\"hww-step-card\">\n      <div class=\"hww-step-heading\">\n        <span class=\"hww-step-number\">STEP 01</span>\n        <svg class=\"hww-step-icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><rect x=\"3\" y=\"5\" width=\"18\" height=\"16\" rx=\"2\"></rect><path d=\"M3 10h18M8 3v4M16 3v4\"></path></svg>\n      </div>\n      <h3>Choose your event</h3>\n      <p>Browse upcoming events, or tell us what you have in mind. If it isn\'t listed, ask and we\'ll do our best to find it for you.</p>\n    </article>\n    <div class=\"hww-connector\" aria-hidden=\"true\"></div>\n    <section class=\"hww-step-choice\">\n      <div class=\"hww-choice-heading\">\n        <span class=\"hww-step-number\">STEP 02</span>\n        <span class=\"hww-choice-instruction\">Choose one</span>\n      </div>\n      <a class=\"hww-choice-card\" href=\"/events\">\n        <div class=\"hww-choice-card-heading\">\n          <span class=\"hww-choice-label\">TICKETS ONLY</span>\n          <svg class=\"hww-step-icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><path d=\"M7 4h10v9H7zM4 13h16v3H4zM6 16v4M18 16v4\"></path></svg>\n        </div>\n        <h3>Select your seats</h3>\n        <p>Pick your seating area from our interactive venue maps, then go straight to secure payment.</p>\n        <span class=\"hww-choice-action\">Continue to Step 3 →</span>\n      </a>\n      <div class=\"hww-or\" aria-hidden=\"true\">OR</div>\n      <a class=\"hww-choice-card\" href=\"/contact-us\">\n        <div class=\"hww-choice-card-heading\">\n          <span class=\"hww-choice-label\">FULL TRIP</span>\n          <svg class=\"hww-step-icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><rect x=\"3\" y=\"7\" width=\"18\" height=\"13\" rx=\"2\"></rect><path d=\"M8 7V5a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2M3 13h18\"></path></svg>\n        </div>\n        <h3>Build your full trip</h3>\n        <p>Want the full package? We\'ll design an itinerary including travel and accommodation, based on your group size and preferences.</p>\n        <span class=\"hww-choice-action\">Continue to Step 3 →</span>\n      </a>\n    </section>\n    <div class=\"hww-connector\" aria-hidden=\"true\"></div>\n    <article class=\"hww-step-card\">\n      <div class=\"hww-step-heading\">\n        <span class=\"hww-step-number\">STEP 03</span>\n        <svg class=\"hww-step-icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><rect x=\"5\" y=\"11\" width=\"14\" height=\"10\" rx=\"2\"></rect><path d=\"M8 11V8a4 4 0 0 1 8 0v3\"></path></svg>\n      </div>\n      <h3>Pay securely</h3>\n      <p>Pay by card through our secure Stripe checkout, or by a payment link sent to your email. Your booking confirmation arrives instantly.</p>\n    </article>\n    <div class=\"hww-connector\" aria-hidden=\"true\"></div>\n    <article class=\"hww-step-card hww-step-four\">\n      <div class=\"hww-step-heading\">\n        <span class=\"hww-step-number\">STEP 04</span>\n        <svg class=\"hww-step-icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><path d=\"M3 7h18v3a2 2 0 0 0 0 4v3H3v-3a2 2 0 0 0 0-4z\"></path><path d=\"M14 7v10\" stroke-dasharray=\"2 2\"></path></svg>\n      </div>\n      <h3>Get your tickets</h3>\n      <p>Your tickets are sent to your registered email address before the event.</p>\n      <p>If your booking includes pick-up tickets, we\'ll tell you when and where to collect them.</p>\n    </article>\n  </section>\n\n  <section class=\"hww-actions\" aria-label=\"Contact and browse events\">\n    <div class=\"hww-action-links\">\n      <a class=\"hww-action-link hww-browse-link\" href=\"/events\">Browse events</a>\n      <a class=\"hww-action-link\" href=\"/contact-us\">\n        <svg viewBox=\"0 0 24 24\" aria-hidden=\"true\"><path d=\"M21 12a9 9 0 0 1-13.5 7.8L3 21l1.2-4.5A9 9 0 1 1 21 12z\"></path></svg>\n        Message us on WhatsApp\n      </a>\n      <a class=\"hww-action-link\" href=\"/contact-us\">\n        <svg viewBox=\"0 0 24 24\" aria-hidden=\"true\"><rect x=\"3\" y=\"5\" width=\"18\" height=\"14\" rx=\"2\"></rect><path d=\"M3 7l9 6 9-6\"></path></svg>\n        Email us\n      </a>\n    </div>\n    <p class=\"hww-trust\">\n      <span>Genuine tickets from verified sources</span>\n      <span>Secure payment</span>\n      <span>Real people on WhatsApp and email</span>\n    </p>\n  </section>\n\n  <footer class=\"hww-good-to-know\">\n    <p class=\"hww-good-to-know-label\">Good to know</p>\n    <div class=\"hww-good-to-know-grid\">\n      <div>\n        <h3>Genuine tickets, from verified sources</h3>\n        <p>Every ticket we sell comes directly from clubs, venues or authorised suppliers. We don\'t sell tickets we can\'t confirm, and we tell you exactly what you\'re buying.</p>\n      </div>\n      <div>\n        <h3>When and how you receive your tickets</h3>\n        <p>How tickets are delivered depends on the event organiser, but they\'re usually sent electronically to your email. We confirm the method and expected timing on your booking confirmation, so there are no surprises.</p>\n        <p>Many organisers release tickets close to the event, so it\'s normal for delivery to happen in the final days. Your booking is confirmed and secured from the moment you pay, and we\'ll keep you informed until your tickets arrive.</p>\n      </div>\n      <div>\n        <h3>Travel, arranged around the event</h3>\n        <p>A match or race is only part of the trip. Our packages bring the essentials together, so you can focus on being there. A package can include:</p>\n        <ul>\n          <li>Match or event tickets, including hospitality options</li>\n          <li>Return flights</li>\n          <li>Hotel stays close to the venue or city centre</li>\n          <li>Airport and venue transfers</li>\n          <li>Extras such as golf bookings and cultural visits</li>\n        </ul>\n        <p>Travelling as a couple, a family, a group of friends or a corporate party? Tell us your dates, budget and preferences and we\'ll shape a package that fits. Group and corporate bookings are welcome.</p>\n      </div>\n      <div>\n        <h3>Secure payment, clear terms</h3>\n        <p>Payments are processed securely through Stripe, with encrypted checkout. You can pay online at checkout, or through a secure payment link sent to your email. Your booking confirmation arrives instantly.</p>\n        <p><b>If an event is cancelled:</b> if the organiser cancels an event, we\'ll refund your tickets once the organiser has refunded Rondo.</p>\n        <p><b>If an event is postponed:</b> your tickets remain valid for the new date. We\'ll share any updates about the postponement with the person who made the booking.</p>\n      </div>\n      <div>\n        <h3>Here when you need us</h3>\n        <p>You\'ll speak to a real person who knows your booking, before you travel and on event day.</p>\n        <ul>\n          <li>Email</li>\n          <li>WhatsApp</li>\n        </ul>\n      </div>\n    </div>\n  </footer>\n</div>', 'Learn how booking with Rondo works, from choosing an event to receiving your tickets.', 'published', 'How We Work | Rondo Sports Tickets', 'Learn how booking with Rondo works, from choosing an event to receiving your tickets.', NULL, 'html', 'default', NULL, '2026-11-15 10:56:07', NULL, 3, 0, NULL, '2026-11-15 10:56:07', '2026-11-15 11:22:29', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `contact_page_settings`
--

CREATE TABLE `contact_page_settings` (
  `id` int(11) NOT NULL,
  `banner_image_url` varchar(1000) DEFAULT NULL,
  `phone_number` varchar(100) DEFAULT '+44 800 000 0000',
  `whatsapp_number` varchar(100) DEFAULT '',
  `email_address` varchar(255) DEFAULT 'info@rondosports.com',
  `social_facebook` varchar(500) DEFAULT '',
  `social_twitter` varchar(500) DEFAULT '',
  `social_instagram` varchar(500) DEFAULT '',
  `social_linkedin` varchar(500) DEFAULT '',
  `social_youtube` varchar(500) DEFAULT '',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `contact_page_settings`
--

INSERT INTO `contact_page_settings` (`id`, `banner_image_url`, `phone_number`, `whatsapp_number`, `email_address`, `social_facebook`, `social_twitter`, `social_instagram`, `social_linkedin`, `social_youtube`, `created_at`, `updated_at`) VALUES
(1, 'https://api.rondosportstickets.com/images/contact/contact-banner-1781010878.jpg', '', '+971 504328548', 'info@rondosports.com', 'https://www.facebook.com/rondo', '', 'https://www.instagram.com/rondosportstravel/', 'https://www.linkedin.com/company/rondo-sports-tickets/about/?viewAsMember=true', '', '2026-05-06 10:44:51', '2026-06-09 13:14:38');

-- --------------------------------------------------------

--
-- Table structure for table `countries`
--

CREATE TABLE `countries` (
  `id` int(11) NOT NULL,
  `country_code` varchar(3) NOT NULL,
  `country_name` varchar(100) NOT NULL,
  `country_status` tinyint(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `countries`
--

INSERT INTO `countries` (`id`, `country_code`, `country_name`, `country_status`) VALUES
(1, 'AFG', 'Afghanistan', 1),
(2, 'ALB', 'Albania', 1),
(3, 'DZA', 'Algeria', 1),
(4, 'ASM', 'American Samoa', 1),
(5, 'AND', 'Andorra', 1),
(6, 'AGO', 'Angola', 1),
(7, 'AIA', 'Anguilla', 1),
(8, 'ATA', 'Antarctica', 1),
(9, 'ATG', 'Antigua and Barbuda', 1),
(10, 'ARG', 'Argentina', 1),
(11, 'ARM', 'Armenia', 1),
(12, 'ABW', 'Aruba', 1),
(13, 'AUS', 'Australia', 1),
(14, 'AUT', 'Austria', 1),
(15, 'AZE', 'Azerbaijan', 1),
(16, 'BHS', 'Bahamas', 1),
(17, 'BHR', 'Bahrain', 1),
(18, 'BGD', 'Bangladesh', 1),
(19, 'BRB', 'Barbados', 1),
(20, 'BLR', 'Belarus', 1),
(21, 'BEL', 'Belgium', 1),
(22, 'BLZ', 'Belize', 1),
(23, 'BEN', 'Benin', 1),
(24, 'BMU', 'Bermuda', 1),
(25, 'BTN', 'Bhutan', 1),
(26, 'BOL', 'Bolivia', 1),
(27, 'BIH', 'Bosnia and Herzegovina', 1),
(28, 'BWA', 'Botswana', 1),
(29, 'BVT', 'Bouvet Island', 1),
(30, 'BRA', 'Brazil', 1),
(31, 'IOT', 'British Indian Ocean Territory', 1),
(32, 'BRN', 'Brunei Darussalam', 1),
(33, 'BGR', 'Bulgaria', 1),
(34, 'BFA', 'Burkina Faso', 1),
(35, 'BDI', 'Burundi', 1),
(36, 'KHM', 'Cambodia', 1),
(37, 'CMR', 'Cameroon', 1),
(38, 'CAN', 'Canada', 1),
(39, 'CPV', 'Cape Verde', 1),
(40, 'CYM', 'Cayman Islands', 1),
(41, 'CAF', 'Central African Republic', 1),
(42, 'TCD', 'Chad', 1),
(43, 'CHL', 'Chile', 1),
(44, 'CHN', 'China', 1),
(45, 'CXR', 'Christmas Island', 1),
(46, 'CCK', 'Cocos (Keeling) Islands', 1),
(47, 'COL', 'Colombia', 1),
(48, 'COM', 'Comoros', 1),
(49, 'COG', 'Congo', 1),
(50, 'COD', 'Congo, Democratic Republic', 1),
(51, 'COK', 'Cook Islands', 1),
(52, 'CRI', 'Costa Rica', 1),
(53, 'CIV', 'Cote D\'Ivoire', 1),
(54, 'HRV', 'Croatia', 1),
(55, 'CUB', 'Cuba', 1),
(56, 'CYP', 'Cyprus', 1),
(57, 'CZE', 'Czech Republic', 1),
(58, 'DNK', 'Denmark', 1),
(59, 'DJI', 'Djibouti', 1),
(60, 'DMA', 'Dominica', 1),
(61, 'DOM', 'Dominican Republic', 1),
(62, 'ECU', 'Ecuador', 1),
(63, 'EGY', 'Egypt', 1),
(64, 'SLV', 'El Salvador', 1),
(65, 'GNQ', 'Equatorial Guinea', 1),
(66, 'ERI', 'Eritrea', 1),
(67, 'EST', 'Estonia', 1),
(68, 'ETH', 'Ethiopia', 1),
(69, 'FLK', 'Falkland Islands (Malvinas)', 1),
(70, 'FRO', 'Faroe Islands', 1),
(71, 'FJI', 'Fiji', 1),
(72, 'FIN', 'Finland', 1),
(73, 'FRA', 'France', 1),
(74, 'GUF', 'French Guiana', 1),
(75, 'PYF', 'French Polynesia', 1),
(76, 'ATF', 'French Southern Territories', 1),
(77, 'GAB', 'Gabon', 1),
(78, 'GMB', 'Gambia', 1),
(79, 'GEO', 'Georgia', 1),
(80, 'DEU', 'Germany', 1),
(81, 'GHA', 'Ghana', 1),
(82, 'GIB', 'Gibraltar', 1),
(83, 'GRC', 'Greece', 1),
(84, 'GRL', 'Greenland', 1),
(85, 'GRD', 'Grenada', 1),
(86, 'GLP', 'Guadeloupe', 1),
(87, 'GUM', 'Guam', 1),
(88, 'GTM', 'Guatemala', 1),
(89, 'GGY', 'Guernsey', 1),
(90, 'GIN', 'Guinea', 1),
(91, 'GNB', 'Guinea-Bissau', 1),
(92, 'GUY', 'Guyana', 1),
(93, 'HTI', 'Haiti', 1),
(94, 'HMD', 'Heard Island and Mcdonald Islands', 1),
(95, 'VAT', 'Holy See (Vatican City State)', 1),
(96, 'HND', 'Honduras', 1),
(97, 'HKG', 'Hong Kong', 1),
(98, 'HUN', 'Hungary', 1),
(99, 'ISL', 'Iceland', 1),
(100, 'IND', 'India', 1),
(101, 'IDN', 'Indonesia', 1),
(102, 'IRN', 'Iran', 1),
(103, 'IRQ', 'Iraq', 1),
(104, 'IRL', 'Ireland', 1),
(105, 'IMN', 'Isle of Man', 1),
(106, 'ISR', 'Israel', 1),
(107, 'ITA', 'Italy', 1),
(108, 'JAM', 'Jamaica', 1),
(109, 'JPN', 'Japan', 1),
(110, 'JEY', 'Jersey', 1),
(111, 'JOR', 'Jordan', 1),
(112, 'KAZ', 'Kazakhstan', 1),
(113, 'KEN', 'Kenya', 1),
(114, 'KIR', 'Kiribati', 1),
(115, 'PRK', 'Korea, North', 1),
(116, 'KOR', 'Korea, South', 1),
(117, 'KWT', 'Kuwait', 1),
(118, 'KGZ', 'Kyrgyzstan', 1),
(119, 'LAO', 'Laos', 1),
(120, 'LVA', 'Latvia', 1),
(121, 'LBN', 'Lebanon', 1),
(122, 'LSO', 'Lesotho', 1),
(123, 'LBR', 'Liberia', 1),
(124, 'LBY', 'Libya', 1),
(125, 'LIE', 'Liechtenstein', 1),
(126, 'LTU', 'Lithuania', 1),
(127, 'LUX', 'Luxembourg', 1),
(128, 'MAC', 'Macao', 1),
(129, 'MKD', 'North Macedonia', 1),
(130, 'MDG', 'Madagascar', 1),
(131, 'MWI', 'Malawi', 1),
(132, 'MYS', 'Malaysia', 1),
(133, 'MDV', 'Maldives', 1),
(134, 'MLI', 'Mali', 1),
(135, 'MLT', 'Malta', 1),
(136, 'MHL', 'Marshall Islands', 1),
(137, 'MTQ', 'Martinique', 1),
(138, 'MRT', 'Mauritania', 1),
(139, 'MUS', 'Mauritius', 1),
(140, 'MYT', 'Mayotte', 1),
(141, 'MEX', 'Mexico', 1),
(142, 'FSM', 'Micronesia', 1),
(143, 'MDA', 'Moldova', 1),
(144, 'MCO', 'Monaco', 1),
(145, 'MNG', 'Mongolia', 1),
(146, 'MNE', 'Montenegro', 1),
(147, 'MSR', 'Montserrat', 1),
(148, 'MAR', 'Morocco', 1),
(149, 'MOZ', 'Mozambique', 1),
(150, 'MMR', 'Myanmar', 1),
(151, 'NAM', 'Namibia', 1),
(152, 'NRU', 'Nauru', 1),
(153, 'NPL', 'Nepal', 1),
(154, 'NLD', 'Netherlands', 1),
(155, 'NCL', 'New Caledonia', 1),
(156, 'NZL', 'New Zealand', 1),
(157, 'NIC', 'Nicaragua', 1),
(158, 'NER', 'Niger', 1),
(159, 'NGA', 'Nigeria', 1),
(160, 'NIU', 'Niue', 1),
(161, 'NFK', 'Norfolk Island', 1),
(162, 'MNP', 'Northern Mariana Islands', 1),
(163, 'NOR', 'Norway', 1),
(164, 'OMN', 'Oman', 1),
(165, 'PAK', 'Pakistan', 1),
(166, 'PLW', 'Palau', 1),
(167, 'PSE', 'Palestine', 1),
(168, 'PAN', 'Panama', 1),
(169, 'PNG', 'Papua New Guinea', 1),
(170, 'PRY', 'Paraguay', 1),
(171, 'PER', 'Peru', 1),
(172, 'PHL', 'Philippines', 1),
(173, 'PCN', 'Pitcairn', 1),
(174, 'POL', 'Poland', 1),
(175, 'PRT', 'Portugal', 1),
(176, 'PRI', 'Puerto Rico', 1),
(177, 'QAT', 'Qatar', 1),
(178, 'REU', 'Reunion', 1),
(179, 'ROU', 'Romania', 1),
(180, 'RUS', 'Russia', 1),
(181, 'RWA', 'Rwanda', 1),
(182, 'SHN', 'Saint Helena', 1),
(183, 'KNA', 'Saint Kitts and Nevis', 1),
(184, 'LCA', 'Saint Lucia', 1),
(185, 'SPM', 'Saint Pierre and Miquelon', 1),
(186, 'VCT', 'Saint Vincent and the Grenadines', 1),
(187, 'WSM', 'Samoa', 1),
(188, 'SMR', 'San Marino', 1),
(189, 'STP', 'Sao Tome and Principe', 1),
(190, 'SAU', 'Saudi Arabia', 1),
(191, 'SEN', 'Senegal', 1),
(192, 'SRB', 'Serbia', 1),
(193, 'SYC', 'Seychelles', 1),
(194, 'SLE', 'Sierra Leone', 1),
(195, 'SGP', 'Singapore', 1),
(196, 'SVK', 'Slovakia', 1),
(197, 'SVN', 'Slovenia', 1),
(198, 'SLB', 'Solomon Islands', 1),
(199, 'SOM', 'Somalia', 1),
(200, 'ZAF', 'South Africa', 1),
(201, 'SGS', 'South Georgia and the South Sandwich Islands', 1),
(202, 'SSD', 'South Sudan', 1),
(203, 'ESP', 'Spain', 1),
(204, 'LKA', 'Sri Lanka', 1),
(205, 'SDN', 'Sudan', 1),
(206, 'SUR', 'Suriname', 1),
(207, 'SJM', 'Svalbard and Jan Mayen', 1),
(208, 'SWZ', 'Eswatini', 1),
(209, 'SWE', 'Sweden', 1),
(210, 'CHE', 'Switzerland', 1),
(211, 'SYR', 'Syria', 1),
(212, 'TWN', 'Taiwan', 1),
(213, 'TJK', 'Tajikistan', 1),
(214, 'TZA', 'Tanzania', 1),
(215, 'THA', 'Thailand', 1),
(216, 'TLS', 'Timor-Leste', 1),
(217, 'TGO', 'Togo', 1),
(218, 'TKL', 'Tokelau', 1),
(219, 'TON', 'Tonga', 1),
(220, 'TTO', 'Trinidad and Tobago', 1),
(221, 'TUN', 'Tunisia', 1),
(222, 'TUR', 'Turkey', 1),
(223, 'TKM', 'Turkmenistan', 1),
(224, 'TCA', 'Turks and Caicos Islands', 1),
(225, 'TUV', 'Tuvalu', 1),
(226, 'UGA', 'Uganda', 1),
(227, 'UKR', 'Ukraine', 1),
(228, 'ARE', 'United Arab Emirates', 1),
(229, 'GBR', 'United Kingdom', 1),
(230, 'USA', 'United States', 1),
(231, 'UMI', 'United States Minor Outlying Islands', 1),
(232, 'URY', 'Uruguay', 1),
(233, 'UZB', 'Uzbekistan', 1),
(234, 'VUT', 'Vanuatu', 1),
(235, 'VEN', 'Venezuela', 1),
(236, 'VNM', 'Vietnam', 1),
(237, 'VGB', 'Virgin Islands, British', 1),
(238, 'VIR', 'Virgin Islands, U.S.', 1),
(239, 'WLF', 'Wallis and Futuna', 1),
(240, 'ESH', 'Western Sahara', 1),
(241, 'YEM', 'Yemen', 1),
(242, 'ZMB', 'Zambia', 1),
(243, 'ZWE', 'Zimbabwe', 1);

-- --------------------------------------------------------

--
-- Table structure for table `currencies`
--

CREATE TABLE `currencies` (
  `id` int(10) UNSIGNED NOT NULL,
  `code` varchar(3) NOT NULL COMMENT 'ISO 4217 currency code (e.g., USD, EUR)',
  `name` varchar(100) NOT NULL COMMENT 'Full currency name',
  `symbol` varchar(10) NOT NULL COMMENT 'Currency symbol (e.g., $, €, £)',
  `is_active` tinyint(1) NOT NULL DEFAULT 1 COMMENT 'Whether currency is available for selection',
  `is_default` tinyint(1) NOT NULL DEFAULT 0 COMMENT 'Whether this is the default currency',
  `sort_order` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Display order',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `created_by` int(10) UNSIGNED DEFAULT NULL COMMENT 'Admin who created this currency',
  `updated_by` int(10) UNSIGNED DEFAULT NULL COMMENT 'Admin who last updated this currency'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Currency management for the platform';

--
-- Dumping data for table `currencies`
--

INSERT INTO `currencies` (`id`, `code`, `name`, `symbol`, `is_active`, `is_default`, `sort_order`, `created_at`, `updated_at`, `created_by`, `updated_by`) VALUES
(1, 'USD', 'US Dollar', '$', 1, 1, 1, '2026-02-11 17:23:47', '2026-02-11 17:23:47', NULL, NULL),
(2, 'EUR', 'Euro', '€', 1, 0, 2, '2026-02-11 17:23:47', '2026-02-11 17:23:47', NULL, NULL),
(3, 'GBP', 'British Pound', '£', 1, 0, 3, '2026-02-11 17:23:47', '2026-02-11 17:23:47', NULL, NULL),
(5, 'INR', 'Indian Rupee', '₹', 1, 0, 5, '2026-02-11 17:23:47', '2026-02-13 05:48:47', NULL, NULL),
(8, 'AUD', 'Australian Dollar', 'A$', 1, 0, 8, '2026-02-11 17:23:47', '2026-02-13 08:39:50', NULL, NULL),
(9, 'CAD', 'Canadian Dollar', 'C$', 0, 0, 9, '2026-02-11 17:23:47', '2026-02-12 04:27:45', NULL, NULL),
(10, 'JPY', 'Japanese Yen', '¥', 1, 0, 10, '2026-02-11 17:23:47', '2026-02-13 08:39:54', NULL, NULL),
(12, 'BRL', 'Brazilian Real', 'BR$', 0, 0, 6, '2026-02-12 04:41:31', '2026-02-13 08:39:36', 3, NULL);

-- --------------------------------------------------------

--
-- Table structure for table `customer_activity_logs`
--

CREATE TABLE `customer_activity_logs` (
  `id` bigint(20) NOT NULL,
  `customer_id` bigint(20) UNSIGNED NOT NULL,
  `admin_user_id` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who performed the action (if applicable)',
  `action` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Action performed (login, profile_update, status_change, etc.)',
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Detailed description of the action',
  `ip_address` varchar(45) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'IP address where action originated',
  `user_agent` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Browser/device information',
  `metadata` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Additional action metadata',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `customer_sessions`
--

CREATE TABLE `customer_sessions` (
  `id` int(11) NOT NULL,
  `customer_id` bigint(20) UNSIGNED NOT NULL,
  `token_hash` varchar(255) NOT NULL COMMENT 'JWT token hash for security',
  `refresh_token_hash` varchar(255) DEFAULT NULL COMMENT 'Refresh token hash',
  `device_info` text DEFAULT NULL COMMENT 'Device/browser information',
  `ip_address` varchar(45) DEFAULT NULL COMMENT 'IP address of the session',
  `expires_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp() COMMENT 'Token expiry timestamp',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Customer JWT session management';

--
-- Dumping data for table `customer_sessions`
--

INSERT INTO `customer_sessions` (`id`, `customer_id`, `token_hash`, `refresh_token_hash`, `device_info`, `ip_address`, `expires_at`, `created_at`, `updated_at`) VALUES
(107, 21, '55d3208663af2157dda0b508181eb2afd93ab10b50a43cf73693e85473a668da', '23ad847d525f9828b1a00e56a20093bd4799b33ab88a4aaaca6a66fd47c91857', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36 Edg/159.0.0.0', '127.0.0.1', '2026-12-31 09:35:12', '2026-12-31 08:35:12', '2026-12-31 08:35:12');

-- --------------------------------------------------------

--
-- Table structure for table `customer_users`
--

CREATE TABLE `customer_users` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `customer_id` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Generated unique customer identifier',
  `first_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Customer first name',
  `last_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Customer last name',
  `email` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Customer email address',
  `phone` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Customer phone number',
  `status` enum('active','inactive','blocked','deleted','pending_verification') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending_verification' COMMENT 'Customer account status including email verification',
  `total_bookings` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Total number of bookings made',
  `total_spent` decimal(12,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Total amount spent',
  `average_booking_value` decimal(10,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Average booking value',
  `last_booking_at` timestamp NULL DEFAULT NULL COMMENT 'Date of most recent booking',
  `first_booking_at` timestamp NULL DEFAULT NULL COMMENT 'Date of first booking',
  `preferred_sports` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Sports preferences based on booking history',
  `marketing_consent` tinyint(1) NOT NULL DEFAULT 0 COMMENT 'Marketing communication consent',
  `notes` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Admin notes about customer',
  `blocked_reason` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Reason for blocking if status is blocked',
  `blocked_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who blocked the customer',
  `blocked_at` timestamp NULL DEFAULT NULL COMMENT 'When customer was blocked',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `password_hash` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Customer password hash for authentication',
  `email_verified` tinyint(1) DEFAULT 0 COMMENT 'Email verification status',
  `email_verification_token` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Email verification token',
  `password_reset_token` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Password reset token',
  `password_reset_expires` timestamp NULL DEFAULT NULL COMMENT 'Password reset token expiry',
  `last_login` timestamp NULL DEFAULT NULL COMMENT 'Last successful login timestamp',
  `street` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Street name',
  `house_number` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Customer last name',
  `zipcode` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Zip code',
  `city` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'City name',
  `country_code` varchar(5) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Country code for phone number',
  `failed_login_attempts` int(11) DEFAULT 0 COMMENT 'Count of failed login attempts',
  `locked_until` timestamp NULL DEFAULT NULL COMMENT 'Account lock expiry time',
  `two_factor_enabled` tinyint(1) DEFAULT 0 COMMENT 'Two-factor authentication status',
  `two_factor_secret` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Two-factor authentication secret',
  `date_of_birth` date DEFAULT NULL COMMENT 'Customer date of birth',
  `gender` enum('male','female','other','prefer_not_to_say') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Customer gender'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `customer_users`
--

INSERT INTO `customer_users` (`id`, `customer_id`, `first_name`, `last_name`, `email`, `phone`, `status`, `total_bookings`, `total_spent`, `average_booking_value`, `last_booking_at`, `first_booking_at`, `preferred_sports`, `marketing_consent`, `notes`, `blocked_reason`, `blocked_by`, `blocked_at`, `created_at`, `updated_at`, `password_hash`, `email_verified`, `email_verification_token`, `password_reset_token`, `password_reset_expires`, `last_login`, `street`, `house_number`, `zipcode`, `city`, `country_code`, `failed_login_attempts`, `locked_until`, `two_factor_enabled`, `two_factor_secret`, `date_of_birth`, `gender`) VALUES
(20, 'CUST18854696', 'Ajit', 'Joy', 'ajit@redberries.ae', '0508380213', 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-03-12 06:40:36', '2026-06-18 10:36:17', '$2y$10$fqVLDk1GFhoWIoENi1RareVXpo3yru8Dpuvdwlks01N4JpJni/hja', 1, NULL, NULL, NULL, '2026-06-18 10:36:17', 'Al Ansari', '317', '00000', 'DXB', 'ARE', 0, NULL, 0, NULL, NULL, NULL),
(21, 'CUST01260340', 'Jipin', 'Kumar M', 'jipinm@gmail.com', '8129836080', 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-03-13 06:03:18', '2026-12-31 08:35:12', '$2y$10$pbhcmTuwMisiOfPU9TIqK.fOFTxcjncS3MiU3fFdNLf6.LS0tzKGS', 1, NULL, NULL, NULL, '2026-12-31 04:05:12', 'Parambathoor', '234', '689506', 'Chengannur', 'IND', 0, NULL, 0, NULL, NULL, NULL),
(22, 'CUST75700527', 'William', 'Shaw', 'william.shaw@hotmail.co.uk', '+971504328548', 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-04-14 19:29:09', '2026-09-25 06:46:24', '$2y$10$V.9yRHsBr1Du7HdqG3zcE.Gnh5i/AMit2vriNS/c8I2T6GZ23xSd2', 1, NULL, '1e3e9cf92d1c552a8d34898d3fe9c30473114515293425fc4c89d8d4f52780ca', '2026-05-26 16:24:30', '2026-09-25 06:46:24', 'Al Zeina', '17', '0000', 'Abu Dhabi', 'ARE', 0, NULL, 0, NULL, NULL, NULL),
(23, 'CUST45075466', 'William', 'Shaw', 'willshaw701@hotmail.co.uk', '+971504328548', 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-05-26 15:27:08', '2026-05-26 15:27:08', '$2y$10$Us0cbKfQE0LzfXfDnEpNVO9WIyvNmA99d3Zw8mOd0q0/hHfHh.hdG', 1, NULL, NULL, NULL, NULL, 'Al Zeina', '17', '0000', 'Abu Dhabi', 'ARE', 0, NULL, 0, NULL, NULL, NULL),
(24, 'CUST13720296', 'William', 'Shaw', 'william.shaw@adia.ae', '+971504328548', 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-05-26 15:27:51', '2026-05-26 15:27:51', '$2y$10$T6TyaXBC6RAfFp2PAvFw8OU22lgVN0lGoKr1D8G31WcF0ginXDUQi', 1, NULL, NULL, NULL, NULL, 'Al Zeina', '17', '0000', 'Abu Dhabi', 'ARE', 0, NULL, 0, NULL, NULL, NULL),
(25, 'CUST49928399', 'Will', 'Shaw', 'will@rondosportstickets.com', NULL, 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-06-02 07:59:40', '2026-06-02 07:59:40', '$2y$10$xQxpCkRd/8NgIFzR3rpQcuQMkY3fDCKFMmz7fqfK0lXVuLJnZG9T2', 1, NULL, NULL, NULL, NULL, 'Dunks Green Road', 'The Roses', '000000', 'Tonbridge', 'GBR', 0, NULL, 0, NULL, NULL, NULL),
(26, 'CUST87662062', 'febin', 'Malayil', 'febin@redberries.ae', NULL, 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-06-09 05:57:22', '2026-06-18 05:36:28', '$2y$10$F7TkRcOAklIbTHW9q6Jx3OdCrb4IuznHku7BQLNqNcU5KG3oxxd46', 1, NULL, NULL, NULL, '2026-06-18 05:36:28', 'Al rabat', '317', '000000', 'Dubai', 'ARE', 0, NULL, 0, NULL, NULL, NULL),
(27, 'CUST81947568', 'Febin', 'Malay', 'febinrb@gmail.com', NULL, 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-06-09 06:02:08', '2026-06-09 06:02:08', '$2y$10$Ex9CXgFAjhs97FtlSag7x.6czNx1zvb6CN20s/15kyS0ZZYDWIjTG', 1, NULL, NULL, NULL, NULL, 'Al rabat', '317', '000000', 'Dubai', 'ARE', 0, NULL, 0, NULL, NULL, NULL),
(28, 'CUST42456121', 'Jipin', 'Kumar M', 'jipinm+123@gmail.com', '8129836080', 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-06-10 04:14:02', '2026-07-20 10:41:25', '$2y$10$/Mv97RvQeSZ.741OX8rW2ezK0SUzGhNaxprPs/pD.cBdJ2TNWb/O.', 1, '15944573f65d2cc68c7a83614905b1bc0e4d9faec21af524ab7ec656e06c839c', NULL, NULL, '2026-07-20 10:41:25', 'Ellittekattil', 'Parumala', '689506', 'Chengannur', 'IND', 0, NULL, 0, NULL, NULL, NULL),
(29, 'CUST87619945', 'Emily Ann', 'Driver', 'emily.driver@clarksons.com', '0543447744', 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-06-15 11:04:19', '2026-06-15 11:17:16', '$2y$10$WnSB2FIg67iYDlzherXq6.cacpTPcaweydUjIlITibFbKs7nYjyxG', 1, 'a27547766eacf43608e430a689ecadd16f7ed714e4fbfd8c98a5cfe8c13f752c', NULL, NULL, '2026-06-15 11:17:16', 'Dunks Green Road', 'The Roses', '000000', 'Tonbridge', 'ARE', 0, NULL, 0, NULL, NULL, NULL),
(30, 'CUST04423498', 'Mark', 'Thompson', 'thompsonmarkb@gmail.com', '07753450891', 'active', 0, 0.00, 0.00, NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL, '2026-11-03 20:51:51', '2026-11-03 20:52:04', '$2y$10$kVTeeiuiYs8jCgWoncEGVeLAJZaj8xbDpw19X8FKrcMV7nxca4Yne', 1, '094d071d335160bb7146d7fb19f63c964f3a1fd059f46eafa9584e513b93074b', NULL, NULL, '2026-11-03 20:52:04', 'LAVENDER GROVE', '5', 'E8 3LU', 'London', 'GBR', 0, NULL, 0, NULL, NULL, NULL);

-- --------------------------------------------------------

--
-- Table structure for table `email_logs`
--

CREATE TABLE `email_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `recipient_email` varchar(255) NOT NULL COMMENT 'Email recipient',
  `recipient_type` enum('customer','admin','system') NOT NULL COMMENT 'Type of recipient',
  `subject` varchar(255) NOT NULL COMMENT 'Email subject line',
  `template_name` varchar(100) DEFAULT NULL COMMENT 'Email template used',
  `status` enum('pending','sent','failed','bounced') NOT NULL DEFAULT 'pending' COMMENT 'Email delivery status',
  `provider_message_id` varchar(255) DEFAULT NULL COMMENT 'Email provider message ID',
  `error_message` text DEFAULT NULL COMMENT 'Error details if failed',
  `sent_at` timestamp NULL DEFAULT NULL COMMENT 'When email was sent',
  `opened_at` timestamp NULL DEFAULT NULL COMMENT 'When email was opened (if tracked)',
  `clicked_at` timestamp NULL DEFAULT NULL COMMENT 'When email links were clicked',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Email delivery tracking and audit';

-- --------------------------------------------------------

--
-- Table structure for table `email_templates`
--

CREATE TABLE `email_templates` (
  `id` int(11) NOT NULL,
  `event_key` varchar(100) NOT NULL COMMENT 'Machine key, e.g. email_verification',
  `event_label` varchar(150) NOT NULL COMMENT 'Human-readable label shown in admin UI',
  `subject` varchar(255) NOT NULL COMMENT 'Email subject line',
  `body_html` mediumtext NOT NULL COMMENT 'HTML body; supports {{variable}} placeholders',
  `body_text` mediumtext NOT NULL COMMENT 'Plain-text body; supports {{variable}} placeholders',
  `is_active` tinyint(1) NOT NULL DEFAULT 1 COMMENT '1 = enabled, 0 = disabled (falls back to hardcoded template)',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `email_templates`
--

INSERT INTO `email_templates` (`id`, `event_key`, `event_label`, `subject`, `body_html`, `body_text`, `is_active`, `created_at`, `updated_at`) VALUES
(1, 'email_verification', 'Email Verification', 'Verify your email address — Rondo Sport', '<!DOCTYPE html>\r\n<html lang=\"en\">\r\n<head>\r\n  <meta charset=\"UTF-8\">\r\n  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\r\n  <title>Verify your email address</title>\r\n</head>\r\n<body style=\"margin:0;padding:0;font-family:-apple-system,BlinkMacSystemFont,\'Segoe UI\',Roboto,\'Helvetica Neue\',Arial,sans-serif;background-color:#F7F7F7;color:#1C191D;\">\r\n  <div style=\"max-width:600px;margin:40px auto;background:#fff;border-radius:12px;box-shadow:0 10px 30px rgba(0,0,0,.1);overflow:hidden;\">\r\n    <div style=\"background:#245388;padding:1rem 1.5rem;text-align:center;\">\r\n      <img src=\"https://rondosportstickets.com/logo.png\" alt=\"Rondo Sports Travel\" style=\"height:48px;max-width:180px;display:inline-block;\" />\r\n    </div>\r\n    <div style=\"background:linear-gradient(135deg,#245388 0%,#83ACDC 100%);padding:2rem;text-align:center;\">\r\n      <h1 style=\"margin:0;color:#fff;font-size:1.75rem;font-weight:700;\">Verify Your Email</h1>\r\n      <p style=\"margin:.5rem 0 0;color:rgba(255,255,255,.9);\">One quick step to activate your account</p>\r\n    </div>\r\n    <div style=\"padding:2.5rem;\">\r\n      <p style=\"font-size:1.05rem;\">Hi {{customer_name}},</p>\r\n      <p>Thank you for registering with Rondo Sport. Please click the button below to verify your email address.</p>\r\n      <div style=\"text-align:center;margin:2rem 0;\">\r\n        <a href=\"{{verify_url}}\" style=\"display:inline-block;padding:14px 28px;background:#C0504C;color:#fff;text-decoration:none;border-radius:10px;font-size:1rem;font-weight:600;\">Verify Email Address</a>\r\n      </div>\r\n      <p style=\"color:#808080;font-size:.9rem;\">Or copy and paste this link into your browser:<br>\r\n        <a href=\"{{verify_url}}\" style=\"color:#245388;word-break:break-all;\">{{verify_url}}</a>\r\n      </p>\r\n      <p style=\"color:#808080;font-size:.9rem;\">This link expires in <strong>24 hours</strong>.</p>\r\n      <p style=\"color:#808080;font-size:.85rem;\">If you did not create an account, you can safely ignore this email.</p>\r\n    </div>\r\n    <div style=\"background:#245388;padding:1.5rem;text-align:center;\">\r\n      <img src=\"https://rondosportstickets.com/logo.png\" alt=\"Rondo Sports Travel\" style=\"height:36px;max-width:150px;display:inline-block;margin-bottom:.5rem;\" /><br>\r\n      <p style=\"margin:.4rem 0 0;color:rgba(255,255,255,.8);font-size:.85rem;\">Rondo Sports Travel</p>\r\n    </div>\r\n  </div>\r\n</body>\r\n</html>', 'Verify your email address\r\n\r\nHi {{customer_name}},\r\n\r\nThank you for registering with Rondo Sport. Please verify your email by visiting:\r\n{{verify_url}}\r\n\r\nThis link expires in 24 hours.\r\nIf you did not create an account, ignore this email.\r\n\r\n— Rondo Sports Travel', 1, '2026-05-18 06:43:48', '2026-05-18 06:43:48'),
(2, 'password_reset', 'Password Reset', 'Reset your password — Rondo Sport', '<!DOCTYPE html>\r\n<html lang=\"en\">\r\n<head>\r\n  <meta charset=\"UTF-8\">\r\n  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\r\n  <title>Reset your password</title>\r\n</head>\r\n<body style=\"margin:0;padding:0;font-family:-apple-system,BlinkMacSystemFont,\'Segoe UI\',Roboto,\'Helvetica Neue\',Arial,sans-serif;background-color:#F7F7F7;color:#1C191D;\">\r\n  <div style=\"max-width:600px;margin:40px auto;background:#fff;border-radius:12px;box-shadow:0 10px 30px rgba(0,0,0,.1);overflow:hidden;\">\r\n    <div style=\"background:#245388;padding:1rem 1.5rem;text-align:center;\">\r\n      <img src=\"https://rondosportstickets.com/logo.png\" alt=\"Rondo Sports Travel\" style=\"height:48px;max-width:180px;display:inline-block;\" />\r\n    </div>\r\n    <div style=\"background:linear-gradient(135deg,#C0504C 0%,#DD938C 100%);padding:2rem;text-align:center;\">\r\n      <h1 style=\"margin:0;color:#fff;font-size:1.75rem;font-weight:700;\">Reset Your Password</h1>\r\n      <p style=\"margin:.5rem 0 0;color:rgba(255,255,255,.9);\">We received a request to reset your password</p>\r\n    </div>\r\n    <div style=\"padding:2.5rem;\">\r\n      <p style=\"font-size:1.05rem;\">Hi {{customer_name}},</p>\r\n      <p>We received a request to reset the password for your Rondo Sport account.</p>\r\n      <div style=\"text-align:center;margin:2rem 0;\">\r\n        <a href=\"{{reset_url}}\" style=\"display:inline-block;padding:14px 28px;background:#C0504C;color:#fff;text-decoration:none;border-radius:10px;font-size:1rem;font-weight:600;\">Reset Password</a>\r\n      </div>\r\n      <p style=\"color:#808080;font-size:.9rem;\">Or copy and paste this link into your browser:<br>\r\n        <a href=\"{{reset_url}}\" style=\"color:#C0504C;word-break:break-all;\">{{reset_url}}</a>\r\n      </p>\r\n      <p style=\"color:#808080;font-size:.9rem;\">This link expires in <strong>1 hour</strong>.</p>\r\n      <p style=\"color:#808080;font-size:.85rem;\">If you did not request a password reset, you can safely ignore this email — your password will not be changed.</p>\r\n    </div>\r\n    <div style=\"background:#245388;padding:1.5rem;text-align:center;\">\r\n      <img src=\"https://rondosportstickets.com/logo.png\" alt=\"Rondo Sports Travel\" style=\"height:36px;max-width:150px;display:inline-block;margin-bottom:.5rem;\" /><br>\r\n      <p style=\"margin:.4rem 0 0;color:rgba(255,255,255,.8);font-size:.85rem;\">Rondo Sports Travel</p>\r\n    </div>\r\n  </div>\r\n</body>\r\n</html>', 'Reset your password\r\n\r\nHi {{customer_name}},\r\n\r\nVisit the link below to reset your password (expires in 1 hour):\r\n{{reset_url}}\r\n\r\nIf you did not request this, ignore this email.\r\n\r\n— Rondo Sports Travel', 1, '2026-05-18 06:43:48', '2026-05-18 06:43:48'),
(3, 'email_change_verification', 'Email Change Verification', 'Confirm your new email address — Rondo Sport', '<!DOCTYPE html>\r\n<html lang=\"en\">\r\n<head>\r\n  <meta charset=\"UTF-8\">\r\n  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\r\n  <title>Confirm your new email address</title>\r\n</head>\r\n<body style=\"margin:0;padding:0;font-family:-apple-system,BlinkMacSystemFont,\'Segoe UI\',Roboto,\'Helvetica Neue\',Arial,sans-serif;background-color:#F7F7F7;color:#1C191D;\">\r\n  <div style=\"max-width:600px;margin:40px auto;background:#fff;border-radius:12px;box-shadow:0 10px 30px rgba(0,0,0,.1);overflow:hidden;\">\r\n    <div style=\"background:#245388;padding:1rem 1.5rem;text-align:center;\">\r\n      <img src=\"https://rondosportstickets.com/logo.png\" alt=\"Rondo Sports Travel\" style=\"height:48px;max-width:180px;display:inline-block;\" />\r\n    </div>\r\n    <div style=\"background:linear-gradient(135deg,#245388 0%,#83ACDC 100%);padding:2rem;text-align:center;\">\r\n      <h1 style=\"margin:0;color:#fff;font-size:1.75rem;font-weight:700;\">Confirm Email Change</h1>\r\n      <p style=\"margin:.5rem 0 0;color:rgba(255,255,255,.9);\">Verify your new email address</p>\r\n    </div>\r\n    <div style=\"padding:2.5rem;\">\r\n      <p style=\"font-size:1.05rem;\">Hi {{customer_name}},</p>\r\n      <p>You recently requested to change the email address on your Rondo Sport account to <strong>{{new_email}}</strong>.</p>\r\n      <p>Please click the button below to confirm this change.</p>\r\n      <div style=\"text-align:center;margin:2rem 0;\">\r\n        <a href=\"{{verify_url}}\" style=\"display:inline-block;padding:14px 28px;background:#C0504C;color:#fff;text-decoration:none;border-radius:10px;font-size:1rem;font-weight:600;\">Confirm Email Change</a>\r\n      </div>\r\n      <p style=\"color:#808080;font-size:.9rem;\">Or copy and paste this link into your browser:<br>\r\n        <a href=\"{{verify_url}}\" style=\"color:#245388;word-break:break-all;\">{{verify_url}}</a>\r\n      </p>\r\n      <p style=\"color:#808080;font-size:.9rem;\">This link expires in <strong>24 hours</strong>.</p>\r\n      <p style=\"color:#808080;font-size:.85rem;\">If you did not request this change, please contact support immediately.</p>\r\n    </div>\r\n    <div style=\"background:#245388;padding:1.5rem;text-align:center;\">\r\n      <img src=\"https://rondosportstickets.com/logo.png\" alt=\"Rondo Sports Travel\" style=\"height:36px;max-width:150px;display:inline-block;margin-bottom:.5rem;\" /><br>\r\n      <p style=\"margin:.4rem 0 0;color:rgba(255,255,255,.8);font-size:.85rem;\">Rondo Sports Travel</p>\r\n    </div>\r\n  </div>\r\n</body>\r\n</html>', 'Verify your new email address\r\n\r\nHi {{customer_name}},\r\n\r\nYou requested to change your email to: {{new_email}}\r\n\r\nConfirm this change by visiting:\r\n{{verify_url}}\r\n\r\nIf you did not request this, contact support immediately.\r\n\r\n— Rondo Sports Travel', 1, '2026-05-18 06:43:48', '2026-05-18 06:43:48'),
(4, 'booking_confirmation', 'Booking Confirmation', 'Booking Confirmed ??? {{booking_reference}}', '<p>Hi {{customer_name}},</p><p>Your booking <strong>{{booking_reference}}</strong> for {{event_name}} is confirmed by the supplier. Payment status: {{payment_state}}. Ticket delivery status may remain pending until e-tickets are issued.</p>', 'Hi {{customer_name}}, Your booking {{booking_reference}} for {{event_name}} is confirmed by the supplier. Payment status: {{payment_state}}. Ticket delivery may remain pending.', 1, '2026-05-18 06:43:48', '2026-12-05 15:29:35'),
(5, 'account_created', 'Account Created', 'Welcome to Rondo Sport, {{customer_name}}!', '<!DOCTYPE html>\n<html lang=\"en\">\n<head>\n  <meta charset=\"UTF-8\">\n  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n  <title>Welcome to Rondo Sport</title>\n</head>\n<body style=\"margin:0;padding:0;font-family:-apple-system,BlinkMacSystemFont,\'Segoe UI\',Roboto,\'Helvetica Neue\',Arial,sans-serif;background-color:#F7F7F7;color:#1C191D;\">\n  <div style=\"max-width:600px;margin:40px auto;background:#fff;border-radius:12px;box-shadow:0 10px 30px rgba(0,0,0,.1);overflow:hidden;\">\n\n    <div style=\"background:#245388;padding:1rem 1.5rem;text-align:center;\">\n      <img src=\"https://rondosportstickets.com/logo.png\" alt=\"Rondo Sports Travel\" style=\"height:48px;max-width:180px;display:inline-block;\" />\n    </div>\n\n    <div style=\"background:linear-gradient(135deg,#245388 0%,#83ACDC 100%);padding:2rem;text-align:center;\">\n      <div style=\"width:70px;height:70px;margin:0 auto 1rem;background:rgba(255,255,255,.2);border-radius:50%;display:inline-flex;align-items:center;justify-content:center;font-size:2.25rem;color:#fff;\">&#10003;</div>\n      <h1 style=\"margin:0;color:#fff;font-size:1.75rem;font-weight:700;\">Welcome to Rondo Sport!</h1>\n      <p style=\"margin:.5rem 0 0;color:rgba(255,255,255,.9);\">Your account has been created successfully</p>\n    </div>\n\n    <div style=\"padding:2.5rem;\">\n      <p style=\"font-size:1.05rem;\">Hi {{customer_name}},</p>\n      <p>Thank you for joining Rondo Sport! Your account is now active and ready to use. Start exploring upcoming sports events and book your tickets today.</p>\n\n      <div style=\"background:#F7F7F7;border-radius:10px;padding:1.25rem 1.5rem;margin:1.5rem 0;border:1px solid #C7D9ED;\">\n        <p style=\"margin:0 0 .4rem;font-weight:600;color:#245388;font-size:1rem;\">Your Account Details</p>\n        <p style=\"margin:0;color:#555;font-size:.95rem;\">Email: <strong>{{customer_email}}</strong></p>\n      </div>\n\n      <div style=\"text-align:center;margin:2rem 0;\">\n        <a href=\"{{login_url}}\" style=\"display:inline-block;padding:14px 28px;background:#C0504C;color:#fff;text-decoration:none;border-radius:10px;font-size:1rem;font-weight:600;\">Login to Your Account</a>\n      </div>\n\n      <p style=\"color:#808080;font-size:.9rem;\">If you did not create this account, please contact our support team immediately at <a href=\"mailto:support@rondosport.com\" style=\"color:#245388;\">support@rondosport.com</a>.</p>\n    </div>\n\n    <div style=\"background:#245388;padding:1.5rem;text-align:center;\">\n      <img src=\"https://rondosportstickets.com/logo.png\" alt=\"Rondo Sports Travel\" style=\"height:36px;max-width:150px;display:inline-block;margin-bottom:.5rem;\" /><br>\n      <p style=\"margin:.4rem 0 0;color:rgba(255,255,255,.8);font-size:.85rem;\">Rondo Sports Travel</p>\n    </div>\n\n  </div>\n</body>\n</html>', 'Welcome to Rondo Sport!\n\nHi {{customer_name}},\n\nThank you for joining Rondo Sport! Your account is now active and ready to use.\n\nAccount Details\n---------------\nEmail: {{customer_email}}\n\nLogin to your account:\n{{login_url}}\n\nIf you did not create this account, please contact our support team immediately at support@rondosport.com.\n\n— Rondo Sports Travel', 1, '2026-06-08 07:18:27', '2026-06-08 07:18:27'),
(6, 'booking_reservation_created', 'Booking Reservation Created', 'Tickets temporarily held ??? {{booking_reference}}', '<p>Hi {{customer_name}},</p><p>We have created a temporary ticket reservation for {{event_name}}. This is not yet a confirmed booking. Complete payment and keep this reference: <strong>{{booking_reference}}</strong>.</p><p>Reservation held until {{reservation_deadline}}.</p>', 'Hi {{customer_name}}, Tickets are temporarily held for {{event_name}}. This is not a confirmed booking. Reservation held until {{reservation_deadline}}. Reference: {{booking_reference}}', 1, '2026-12-05 14:54:04', '2026-12-05 14:54:04'),
(7, 'booking_payment_authorized', 'Payment Authorized', 'Payment authorization received ??? {{booking_reference}}', '<p>Hi {{customer_name}},</p><p>Your card authorization for {{amount_currency}} is in place. It is not yet a completed charge. Supplier confirmation is still in progress.</p>', 'Hi {{customer_name}}, Your card authorization for {{amount_currency}} is in place. Supplier confirmation is still in progress. Reference: {{booking_reference}}', 1, '2026-12-05 14:54:04', '2026-12-05 14:54:04'),
(8, 'booking_payment_received', 'Payment Received', 'Payment received ??? supplier confirmation pending ??? {{booking_reference}}', '<p>Hi {{customer_name}},</p><p>We received/verified payment of {{amount_currency}}. Supplier confirmation is still in progress.</p>', 'Hi {{customer_name}}, Payment of {{amount_currency}} was received. Supplier confirmation is still in progress. Reference: {{booking_reference}}', 1, '2026-12-05 14:54:04', '2026-12-05 14:54:04'),
(9, 'booking_retry_update', 'Booking Retry Update', 'We are still confirming your booking ??? {{booking_reference}}', '<p>Hi {{customer_name}},</p><p>Your booking is still being confirmed. Attempt {{attempt_number}} of {{attempt_max}}. Next update or deadline: {{next_update_deadline}}.</p>', 'Hi {{customer_name}}, Your booking is still being confirmed. Attempt {{attempt_number}} of {{attempt_max}}. Reference: {{booking_reference}}', 1, '2026-12-05 14:54:04', '2026-12-05 14:54:04'),
(10, 'booking_failed_final', 'Final Booking Failure', 'We could not confirm your tickets ??? {{booking_reference}}', '<p>Hi {{customer_name}},</p><p>We could not confirm tickets for {{event_name}}. {{recovery_action}}. Reference: {{booking_reference}}.</p>', 'Hi {{customer_name}}, We could not confirm tickets for {{event_name}}. {{recovery_action}}. Reference: {{booking_reference}}', 1, '2026-12-05 14:54:04', '2026-12-05 14:54:04'),
(11, 'booking_refund_initiated', 'Refund Initiated', 'Refund initiated ??? {{booking_reference}}', '<p>Hi {{customer_name}},</p><p>Your refund of {{refund_amount_currency}} has been accepted by the payment provider. Bank/provider posting times may vary.</p>', 'Hi {{customer_name}}, Refund of {{refund_amount_currency}} initiated. Bank/provider posting times may vary. Reference: {{booking_reference}}', 1, '2026-12-05 14:54:04', '2026-12-05 14:54:04'),
(12, 'booking_refund_completed', 'Refund Completed', 'Refund completed ??? {{booking_reference}}', '<p>Hi {{customer_name}},</p><p>The refund of {{refund_amount_currency}} is recorded as completed.</p>', 'Hi {{customer_name}}, Refund of {{refund_amount_currency}} completed. Reference: {{booking_reference}}', 1, '2026-12-05 14:54:04', '2026-12-05 14:54:04'),
(13, 'booking_refund_failed', 'Refund Failed', 'Refund requires attention ??? {{booking_reference}}', '<p>Hi {{customer_name}},</p><p>Your refund could not be completed automatically. Our support team is reviewing the payment.</p>', 'Hi {{customer_name}}, Refund action requires attention. Reference: {{booking_reference}}', 1, '2026-12-05 14:54:04', '2026-12-05 14:54:04'),
(14, 'admin_booking_attention', 'Admin Booking Attention', 'Booking requires attention ??? {{booking_reference}}', '<p>Booking {{booking_reference}} requires operations review. Supplier state: {{supplier_state}}. Payment state: {{payment_state}}. Attempts: {{attempt_number}}.</p>', 'Booking {{booking_reference}} requires operations review. Supplier state: {{supplier_state}}. Payment state: {{payment_state}}.', 1, '2026-12-05 14:54:04', '2026-12-05 14:54:04');

-- --------------------------------------------------------

--
-- Table structure for table `hospitalities`
--

CREATE TABLE `hospitalities` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(255) NOT NULL COMMENT 'Name of the hospitality service',
  `description` text DEFAULT NULL COMMENT 'Description of what the service includes',
  `price_usd` decimal(10,2) DEFAULT NULL COMMENT 'Legacy price field - no longer used for new services',
  `is_active` tinyint(1) NOT NULL DEFAULT 1 COMMENT 'Whether the service is currently available',
  `sort_order` int(11) NOT NULL DEFAULT 0 COMMENT 'Display order for the service',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin user who created the service',
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin user who last updated the service',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Hospitality services management';

--
-- Dumping data for table `hospitalities`
--

INSERT INTO `hospitalities` (`id`, `name`, `description`, `price_usd`, `is_active`, `sort_order`, `created_by`, `updated_by`, `created_at`, `updated_at`) VALUES
(6, 'Cannon Club Level Package', '<p>A VIP seat in the Arsenal Club Level offers an exceptional vantage point to enjoy high-quality Premier League action. Relish the atmosphere from your executive seat and take advantage of the exclusive Club Level food and drink outlets.</p><p></p><p><u>Ticket Includes:</u></p><p>Premium padded seats on Club Level</p><p>Drinks included pre, during halftime and post match.</p><p>Pre-match Hospitality with occasional seating (drinks &amp; food voucher to redeem from club level menu in lounges/bars)</p><p>Halftime Beer/Wine/Soft Drinks</p><p>Matchday programme</p><p>Museum tour voucher on ticket (available on matchdays) and Stadium tour voucher (non-matchday only)</p><p>Arsenal FC Megastore discount voucher on ticket</p><p></p><p>Tickets are located in Home supporters areas. Any guests seen to be openly supporting the opposition are liable to be refused entry or ejected from the stadium without compensation</p>', NULL, 1, 0, 3, 3, '2026-04-02 05:57:15', '2026-04-02 05:57:15'),
(7, 'Woolwich', '<p>Soak up the matchday atmosphere in the Woolwich Restaurant, the exclusive lounge on Club Level - before taking to your premium corner or behind-goal seats. Enjoy champagne on arrival, and free flowing beers, wines, and soft drinks throughout the day.</p><p></p><p>Kick things off with a delicious grazing menu of locally sourced small plates served in a relaxed, casual setting with plenty of seating and perch space. Light bites at half-time and after the game keep you fuelled as you take in all the action.</p><p></p><p><u>Ticket Includes:</u></p><p><span style=\"color: rgb(51, 51, 51);\">Including drinks (beer, wine and soft drinks) in Woolwich</span></p><p>Pre-match grazing menu</p><p>Half-time and post-match light bites</p><p><span style=\"color: rgb(51, 51, 51);\">Match programme</span></p><p></p><p><span style=\"color: rgb(51, 51, 51);\">Away fans and away colors are not allowed</span></p>', NULL, 1, 0, 3, 3, '2026-04-02 06:03:30', '2026-04-02 06:07:19'),
(8, 'Club 1886', '<p>A nod to our founding year, the club 1886 package invites you to unwind in the exclusive yet relaxed Dial Square Gallery. Choose from a thoughtfully curated three-course seasonal menu, served buffet-style. Sip on inclusive drinks, then soak up the match-day atmosphere from premium seats behind the goal or in the corner sections.</p><p></p><p>This package includes:</p><ol><li><p>Premium match seats</p></li><li><p>Inclusive drinks</p></li><li><p>Dial Square Gallery lounge access</p></li><li><p>Curated three-course seasonal menu, buffet style</p></li><li><p>Half-time and post-match light bites</p></li><li><p>Official matchday programme</p></li></ol><p></p>', NULL, 1, 0, 3, 3, '2026-04-02 06:06:15', '2026-04-02 06:06:58'),
(9, 'Trophy Package - Hamilton Straight A', '<p>Experience the British GP from the Fully-covered Hamilton Straight A grandstand located, on the Main Straight with views of the Starting Grid, Finish Line, Pit Lane &amp; Team Garages. Next to a 3-day grandstand ticket, you can take part in a hospitality event on <u>Thursday.</u></p><p></p><p>Kickstart your Grand Prix weekend on <strong><u>Thursday</u></strong> afternoon/evening at an invitation-only, interactive event. It\'s your chance to get closer than ever before to the world of Formula 1. Roam around a section of Silverstone Circuit at your leisure to explore the show cars and displays whilst you delight in complimentary street food and alcoholic beverages and enjoy special guest appearances.</p><p></p><p>The Thursday event includes:</p><ol><li><p>Guided track tour</p></li><li><p>Championship Trophy Photo</p></li><li><p>F1 Insider appearances</p></li></ol><p></p>', NULL, 1, 0, 3, 3, '2026-06-18 07:58:09', '2026-06-18 07:58:09'),
(10, 'Omar Sivori Club', '<p><span style=\"color: rgb(21, 21, 21);\">The Omar Sivori Club offers the very best in corporate hospitality and is specifically designed for those who want to enjoy the spectacle in luxury from one of the best vantage points in Allianz Stadium. The elegant and modern surroundings provide a passionate and social atmosphere for all fans to enjoy.</span></p><p></p><p><u>Ticket includes:</u></p><ol><li><p>Restaurant inside Club Sivori (Exclusive lounge with wide selection of drinks and finger foods at half time and pre/post match)</p></li><li><p>Padded seats</p></li></ol><p></p>', NULL, 1, 0, 3, 3, '2026-06-18 08:02:24', '2026-06-18 08:02:24');

-- --------------------------------------------------------

--
-- Table structure for table `hospitality_assignments`
--

CREATE TABLE `hospitality_assignments` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `hospitality_id` bigint(20) UNSIGNED NOT NULL COMMENT 'FK to hospitalities table',
  `sport_type` varchar(100) DEFAULT NULL COMMENT 'XS2Event sport type slug (e.g., soccer, motorsport, tennis)',
  `tournament_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event tournament ID',
  `team_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event team ID (only for team-based sports)',
  `category_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event category ID — venue-scoped section identifier (e.g. "7df2fbc7f06e4985be92fb263b1f9c63_ctg")',
  `event_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event event ID',
  `ticket_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event ticket ID (most specific level)',
  `venue_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event venue ID — when set, hospitality applies to all events at this venue',
  `venue_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the venue (cached for admin display)',
  `sport_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the sport',
  `tournament_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the tournament',
  `team_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the team',
  `category_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the XS2Event category (e.g. "VIP Tribune"), stored for admin display',
  `event_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the event',
  `ticket_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the ticket category',
  `level` enum('sport','tournament','team','category','event','ticket','venue') NOT NULL COMMENT 'The hierarchy level this assignment targets',
  `is_active` tinyint(1) NOT NULL DEFAULT 1 COMMENT 'Whether this assignment is currently active',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Hierarchical hospitality service assignments (sport > tournament > team > event > ticket)';

--
-- Dumping data for table `hospitality_assignments`
--

INSERT INTO `hospitality_assignments` (`id`, `hospitality_id`, `sport_type`, `tournament_id`, `team_id`, `category_id`, `event_id`, `ticket_id`, `venue_id`, `venue_name`, `sport_name`, `tournament_name`, `team_name`, `category_name`, `event_name`, `ticket_name`, `level`, `is_active`, `created_by`, `updated_by`, `created_at`, `updated_at`) VALUES
(56, 6, 'soccer', 'f341ae42f90a4e27a0e3f4e52015fb64_trn', '3eae14a18975444a8af9d35f4e978f0e_tms', '8cf86e219be8497099fd01f029277edb_ctg', NULL, NULL, NULL, NULL, 'Soccer', 'Premier League', 'Arsenal FC', 'Cannon Club Level Package', NULL, NULL, 'category', 1, 3, 3, '2026-07-01 09:07:40', '2026-07-01 09:07:40'),
(57, 10, 'soccer', 'd4af2a426fbd4fc693f770f416fb3097_trn', 'a2d988e4ddb74c3ca523c9981b04931b_tms', '35a3d507b5ec4946ba6ce3c61c916a82_ctg', NULL, NULL, NULL, NULL, 'Soccer', 'Serie A', 'Juventus FC', 'Omar Sivori Club', NULL, NULL, 'category', 1, 3, 3, '2026-07-01 09:13:01', '2026-07-01 09:13:01');

-- --------------------------------------------------------

--
-- Table structure for table `markup_rules`
--

CREATE TABLE `markup_rules` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `sport_type` varchar(100) DEFAULT NULL COMMENT 'XS2Event sport type slug (e.g., soccer, motorsport, tennis)',
  `tournament_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event tournament ID',
  `team_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event team ID (only for team-based sports)',
  `event_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event event ID',
  `ticket_id` varchar(100) DEFAULT NULL COMMENT 'XS2Event ticket ID (most specific level)',
  `markup_type` enum('fixed','percentage') NOT NULL DEFAULT 'fixed' COMMENT 'Type of markup: fixed USD amount or percentage of base price',
  `markup_amount` decimal(10,2) NOT NULL DEFAULT 0.00 COMMENT 'Fixed amount in USD or percentage value depending on markup_type',
  `sport_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the sport',
  `tournament_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the tournament',
  `team_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the team',
  `event_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the event',
  `ticket_name` varchar(255) DEFAULT NULL COMMENT 'Display name for the ticket category',
  `level` enum('sport','tournament','team','event','ticket') NOT NULL COMMENT 'The hierarchy level this rule applies to',
  `is_active` tinyint(1) NOT NULL DEFAULT 1 COMMENT 'Whether this rule is currently active',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Hierarchical markup pricing rules (sport > tournament > team > event > ticket)';

--
-- Dumping data for table `markup_rules`
--

INSERT INTO `markup_rules` (`id`, `sport_type`, `tournament_id`, `team_id`, `event_id`, `ticket_id`, `markup_type`, `markup_amount`, `sport_name`, `tournament_name`, `team_name`, `event_name`, `ticket_name`, `level`, `is_active`, `created_by`, `updated_by`, `created_at`, `updated_at`) VALUES
(20, 'rugby', NULL, NULL, NULL, NULL, 'percentage', 10.00, 'Rugby', NULL, NULL, NULL, NULL, 'sport', 1, 3, 3, '2026-07-13 13:21:09', '2026-07-13 13:21:09'),
(21, 'soccer', NULL, NULL, NULL, NULL, 'percentage', 10.00, 'Soccer', NULL, NULL, NULL, NULL, 'sport', 1, 3, 3, '2026-09-28 07:38:40', '2026-09-28 07:38:40'),
(22, 'tennis', NULL, NULL, NULL, NULL, 'percentage', 10.00, 'Tennis', NULL, NULL, NULL, NULL, 'sport', 1, 3, 3, '2026-09-28 07:39:05', '2026-09-28 07:39:05');

-- --------------------------------------------------------

--
-- Table structure for table `newsletter_subscriptions`
--

CREATE TABLE `newsletter_subscriptions` (
  `id` int(11) NOT NULL,
  `email` varchar(255) NOT NULL,
  `name` varchar(255) DEFAULT NULL COMMENT 'Subscriber name (optional)',
  `subscribed_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `submit_from` varchar(100) NOT NULL DEFAULT 'Newsletter subscription' COMMENT 'Source of subscription: "Newsletter subscription" or "Interest register"'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `newsletter_subscriptions`
--

INSERT INTO `newsletter_subscriptions` (`id`, `email`, `name`, `subscribed_at`, `submit_from`) VALUES
(1, 'ajit@redberries.ae', NULL, '2026-06-08 08:47:13', 'Newsletter subscription'),
(3, 'william.shaw@hotmail.co.uk', NULL, '2026-06-18 07:47:53', 'Newsletter subscription'),
(5, 'derek@abbeyuk.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(6, 'balaji@amhtours.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(7, 'michaela.sales@asa-dmc.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(8, 'kaisar.malik@apextiondmc.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(9, 'alex.t@clear-lifestyle.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(10, 'anurag@dadabhaitravel.ae', NULL, '2026-09-28 07:32:05', 'Admin import'),
(11, 'adesh@dadabhaitravel.ae', NULL, '2026-09-28 07:32:05', 'Admin import'),
(12, 'heba@eetglobal.net', NULL, '2026-09-28 07:32:05', 'Admin import'),
(13, 'silvia.huggett@evanevanstours.co.uk', NULL, '2026-09-28 07:32:05', 'Admin import'),
(14, 'padam@gbdmc.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(15, 'swapnil@gbdmc.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(16, 'umesh@goldentours.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(17, 'hari@mercatortravels.ae', NULL, '2026-09-28 07:32:05', 'Admin import'),
(18, 'jane.nikolov@podiumnetwork.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(19, 'sukhjeet@raynatours.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(20, 'ahmed@raynab2b.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(21, 'sunil@raynab2b.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(22, 'zainullah@regencyholidays.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(23, 'naveed@regencyholidays.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(24, 'dinesh.chelani@satgurutravel.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(25, 'kshitij.mishra@star.tours', NULL, '2026-09-28 07:32:05', 'Admin import'),
(26, 'mohamed@tdstravel.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(27, 'sandeep.shetty@tdstravel.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(28, 'tamer@tdstravel.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(29, 'palmira.errico@ukinbound.org', NULL, '2026-09-28 07:32:05', 'Admin import'),
(30, 'a.kandil@victoria-travels.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(31, 'vandana@wahegurutravels.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(32, 'sagar@wahegurutravels.com', NULL, '2026-09-28 07:32:05', 'Admin import'),
(34, 'emily.driver@clarksons.com', NULL, '2026-09-28 07:35:54', 'Admin import'),
(35, 'thompsonmarkb@gmail.com', NULL, '2026-11-03 21:00:17', 'Newsletter subscription');

-- --------------------------------------------------------

--
-- Table structure for table `notification_outbox`
--

CREATE TABLE `notification_outbox` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED DEFAULT NULL,
  `event_key` varchar(64) NOT NULL,
  `recipient_channel` varchar(16) NOT NULL,
  `recipient` varchar(255) NOT NULL,
  `dedupe_key` varchar(128) NOT NULL,
  `payload_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`payload_json`)),
  `delivery_state` varchar(32) NOT NULL DEFAULT 'pending',
  `retry_count` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `next_attempt_at` datetime NOT NULL,
  `provider_response_reference` varchar(255) DEFAULT NULL,
  `sent_at` datetime DEFAULT NULL,
  `read_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `partners`
--

CREATE TABLE `partners` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(255) NOT NULL COMMENT 'Partner name for admin reference',
  `logo_url` varchar(500) NOT NULL COMMENT 'Partner logo image URL',
  `link_url` varchar(500) DEFAULT NULL COMMENT 'Partner website URL (optional)',
  `link_target` enum('_self','_blank') NOT NULL DEFAULT '_blank' COMMENT 'Link target behavior',
  `status` enum('active','inactive') NOT NULL DEFAULT 'active' COMMENT 'Partner visibility status',
  `position_order` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Display order (lower = first)',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who created this partner',
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who last updated this partner',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Partner logos and links management';

--
-- Dumping data for table `partners`
--

INSERT INTO `partners` (`id`, `name`, `logo_url`, `link_url`, `link_target`, `status`, `position_order`, `created_by`, `updated_by`, `created_at`, `updated_at`) VALUES
(1, 'Manchester United', 'https://api.rondosportstickets.com/images/partners/partner-1-6a27993c7a0af.png', '', '_blank', 'active', 5, 3, 3, '2026-06-09 04:40:27', '2026-06-17 16:14:50'),
(2, 'Liverpool', 'https://api.rondosportstickets.com/images/partners/partner-2-6a27994dcd24e.png', '', '_blank', 'active', 7, 3, 3, '2026-06-09 04:40:44', '2026-06-09 05:44:28'),
(4, 'Bayern', 'https://api.rondosportstickets.com/images/partners/partner-4-6a2799931a15f.png', '', '_blank', 'active', 8, 3, 3, '2026-06-09 04:41:54', '2026-06-09 09:53:10'),
(10, 'Formula 1', 'https://api.rondosportstickets.com/images/partners/partner-10-6a27a716ef966.png', '', '_blank', 'active', 2, 3, 3, '2026-06-09 05:39:34', '2026-06-09 05:40:56'),
(11, 'Wimbledon', 'https://api.rondosportstickets.com/images/partners/partner-11-6a27a8ef3bb4f.png', '', '_blank', 'active', 3, 3, 3, '2026-06-09 05:47:26', '2026-06-17 16:00:58'),
(12, 'Roland Garros', 'https://api.rondosportstickets.com/images/partners/partner-12-6a32c5f88ddf9.png', '', '_blank', 'active', 6, 3, 3, '2026-06-17 16:06:14', '2026-06-17 16:06:34'),
(13, 'Barcelona', 'https://api.rondosportstickets.com/images/partners/partner-13-6a32c65631ae4.png', '', '_blank', 'inactive', 4, 3, 3, '2026-06-17 16:07:49', '2026-06-17 16:16:05'),
(14, 'Arsenal', 'https://api.rondosportstickets.com/images/partners/partner-14-6a32c69a6098c.png', '', '_blank', 'active', 0, 3, 3, '2026-06-17 16:08:58', '2026-06-17 16:08:58'),
(15, 'Real Madrid', 'https://api.rondosportstickets.com/images/partners/partner-15-6a32c7b200480.png', '', '_blank', 'active', 9, 3, 3, '2026-06-17 16:13:37', '2026-06-17 16:15:28');

-- --------------------------------------------------------

--
-- Table structure for table `permissions`
--

CREATE TABLE `permissions` (
  `id` bigint(20) NOT NULL,
  `name` varchar(100) NOT NULL,
  `display_name` varchar(150) NOT NULL,
  `description` text DEFAULT NULL,
  `category` varchar(50) NOT NULL,
  `is_system` tinyint(1) DEFAULT 0,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `permissions`
--

INSERT INTO `permissions` (`id`, `name`, `display_name`, `description`, `category`, `is_system`, `created_at`, `updated_at`) VALUES
(1, 'users.view', 'View Users', 'View user list and details', 'User Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(2, 'users.create', 'Create Users', 'Create new users', 'User Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(3, 'users.edit', 'Edit Users', 'Edit existing users', 'User Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(4, 'users.delete', 'Delete Users', 'Delete users', 'User Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(5, 'users.manage_roles', 'Manage User Roles', 'Assign and change user roles', 'User Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(6, 'roles.view', 'View Roles', 'View role list and details', 'Role Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(7, 'roles.create', 'Create Roles', 'Create new roles', 'Role Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(8, 'roles.edit', 'Edit Roles', 'Edit existing roles', 'Role Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(9, 'roles.delete', 'Delete Roles', 'Delete roles', 'Role Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(10, 'roles.manage_permissions', 'Manage Role Permissions', 'Assign permissions to roles', 'Role Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(11, 'bookings.view', 'View Bookings', 'View booking list and details', 'Booking Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(12, 'bookings.create', 'Create Bookings', 'Create new bookings', 'Booking Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(13, 'bookings.edit', 'Edit Bookings', 'Edit existing bookings', 'Booking Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(14, 'bookings.delete', 'Delete Bookings', 'Delete bookings', 'Booking Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(15, 'bookings.approve', 'Approve Bookings', 'Approve or reject bookings', 'Booking Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(16, 'refunds.view', 'View Refunds', 'View refund requests', 'Refund Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(17, 'refunds.process', 'Process Refunds', 'Process refund requests', 'Refund Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(18, 'refunds.approve', 'Approve Refunds', 'Approve or reject refunds', 'Refund Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(19, 'content.view', 'View Content', 'View content items', 'Content Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(20, 'content.create', 'Create Content', 'Create new content', 'Content Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(21, 'content.edit', 'Edit Content', 'Edit existing content', 'Content Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(22, 'content.delete', 'Delete Content', 'Delete content', 'Content Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(23, 'content.publish', 'Publish Content', 'Publish or unpublish content', 'Content Management', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(24, 'reports.view', 'View Reports', 'View reports and analytics', 'Reports & Analytics', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(25, 'reports.export', 'Export Reports', 'Export reports to various formats', 'Reports & Analytics', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(26, 'analytics.view', 'View Analytics', 'View analytics dashboards', 'Reports & Analytics', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(27, 'system.settings', 'System Settings', 'Manage system settings', 'System Administration', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(28, 'system.logs', 'View System Logs', 'View system and activity logs', 'System Administration', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(29, 'system.backup', 'System Backup', 'Manage system backups', 'System Administration', 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(30, 'customers.view', '', 'View customer list and details', 'Customer Management', 0, '2025-10-13 05:08:34', '2025-10-13 05:08:34'),
(31, 'customers.manage', '', 'Enable/disable customer accounts and manage status', 'Customer Management', 0, '2025-10-13 05:08:34', '2025-10-13 05:08:34'),
(32, 'customers.export', '', 'Export customer data and reports', 'Customer Management', 0, '2025-10-13 05:08:34', '2025-10-13 05:08:34'),
(33, 'customers.notes', '', 'Add and edit customer notes', 'Customer Management', 0, '2025-10-13 05:08:34', '2025-10-13 05:08:34');

-- --------------------------------------------------------

--
-- Table structure for table `refund_requests`
--

CREATE TABLE `refund_requests` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `refund_reference` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Human-readable refund reference',
  `booking_id` bigint(20) UNSIGNED NOT NULL COMMENT 'Reference to original booking',
  `customer_user_id` bigint(20) UNSIGNED NOT NULL COMMENT 'Customer requesting refund',
  `requested_amount` decimal(12,2) UNSIGNED NOT NULL COMMENT 'Amount requested for refund',
  `approved_amount` decimal(12,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Approved refund amount',
  `processing_fee` decimal(8,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Deducted processing fee',
  `net_refund_amount` decimal(12,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Final refund amount',
  `refund_reason` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Customer reason for refund request',
  `refund_type` enum('full','partial','processing_fee_only') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'full' COMMENT 'Type of refund',
  `customer_bank_details` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Customer banking information for refund',
  `status` enum('pending','under_review','approved','rejected','processed','failed') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending' COMMENT 'Refund status',
  `priority` enum('low','normal','high','urgent') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'normal' COMMENT 'Processing priority',
  `reviewed_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who reviewed the request',
  `processed_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who processed the refund',
  `admin_notes` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Internal processing notes',
  `rejection_reason` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Reason for rejection if applicable',
  `payment_system_reference` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Payment gateway refund reference',
  `external_status` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Status from payment processor',
  `requested_at` timestamp NOT NULL DEFAULT current_timestamp() COMMENT 'When refund was requested',
  `reviewed_at` timestamp NULL DEFAULT NULL COMMENT 'When request was reviewed',
  `approved_at` timestamp NULL DEFAULT NULL COMMENT 'When request was approved',
  `processed_at` timestamp NULL DEFAULT NULL COMMENT 'When refund was processed',
  `completed_at` timestamp NULL DEFAULT NULL COMMENT 'When customer received refund',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `revenue_analytics`
--

CREATE TABLE `revenue_analytics` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `analytics_date` date NOT NULL COMMENT 'Date for this analytics record',
  `period_type` enum('daily','weekly','monthly') NOT NULL DEFAULT 'daily' COMMENT 'Analytics period type',
  `total_bookings` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Total bookings for period',
  `confirmed_bookings` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Confirmed bookings',
  `cancelled_bookings` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Cancelled bookings',
  `pending_bookings` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Pending bookings',
  `total_revenue` decimal(15,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Total revenue',
  `confirmed_revenue` decimal(15,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Revenue from confirmed bookings',
  `pending_revenue` decimal(15,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Revenue from pending bookings',
  `refunded_amount` decimal(15,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Total refunds',
  `net_revenue` decimal(15,2) NOT NULL DEFAULT 0.00 COMMENT 'Net revenue after refunds',
  `commission_earned` decimal(12,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Total commission',
  `unique_customers` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Unique customers who booked',
  `new_customers` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'First-time customers',
  `returning_customers` int(10) UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Returning customers',
  `average_booking_value` decimal(10,2) UNSIGNED NOT NULL DEFAULT 0.00 COMMENT 'Average booking value',
  `top_sport_type` varchar(100) DEFAULT NULL COMMENT 'Most popular sport',
  `top_venue` varchar(255) DEFAULT NULL COMMENT 'Most popular venue',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Pre-aggregated analytics data for fast reporting';

-- --------------------------------------------------------

--
-- Table structure for table `roles`
--

CREATE TABLE `roles` (
  `id` bigint(20) NOT NULL,
  `name` varchar(50) NOT NULL,
  `display_name` varchar(100) NOT NULL,
  `description` text DEFAULT NULL,
  `level` int(11) NOT NULL DEFAULT 0,
  `is_system` tinyint(1) DEFAULT 0,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `roles`
--

INSERT INTO `roles` (`id`, `name`, `display_name`, `description`, `level`, `is_system`, `created_at`, `updated_at`) VALUES
(1, 'super_admin', 'Super Administrator', 'Full system access with all permissions', 100, 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(2, 'admin', 'Administrator', 'Administrative access with most permissions', 90, 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(3, 'manager', 'Manager', 'Management access with limited permissions', 75, 1, '2025-10-02 04:59:43', '2025-10-02 04:59:43'),
(4, 'staff', 'Staff', 'Operational access with basic permissions', 50, 0, '2025-10-02 04:59:43', '2025-10-12 20:41:10');

-- --------------------------------------------------------

--
-- Table structure for table `role_permissions`
--

CREATE TABLE `role_permissions` (
  `id` bigint(20) NOT NULL,
  `role_id` bigint(20) NOT NULL,
  `permission_id` bigint(20) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `role_permissions`
--

INSERT INTO `role_permissions` (`id`, `role_id`, `permission_id`, `created_at`) VALUES
(1, 1, 11, '2025-10-02 04:59:43'),
(2, 1, 12, '2025-10-02 04:59:43'),
(3, 1, 13, '2025-10-02 04:59:43'),
(4, 1, 14, '2025-10-02 04:59:43'),
(5, 1, 15, '2025-10-02 04:59:43'),
(6, 1, 19, '2025-10-02 04:59:43'),
(7, 1, 20, '2025-10-02 04:59:43'),
(8, 1, 21, '2025-10-02 04:59:43'),
(9, 1, 22, '2025-10-02 04:59:43'),
(10, 1, 23, '2025-10-02 04:59:43'),
(11, 1, 16, '2025-10-02 04:59:43'),
(12, 1, 17, '2025-10-02 04:59:43'),
(13, 1, 18, '2025-10-02 04:59:43'),
(14, 1, 24, '2025-10-02 04:59:43'),
(15, 1, 25, '2025-10-02 04:59:43'),
(16, 1, 26, '2025-10-02 04:59:43'),
(17, 1, 6, '2025-10-02 04:59:43'),
(18, 1, 7, '2025-10-02 04:59:43'),
(19, 1, 8, '2025-10-02 04:59:43'),
(20, 1, 9, '2025-10-02 04:59:43'),
(21, 1, 10, '2025-10-02 04:59:43'),
(22, 1, 27, '2025-10-02 04:59:43'),
(23, 1, 28, '2025-10-02 04:59:43'),
(24, 1, 29, '2025-10-02 04:59:43'),
(25, 1, 1, '2025-10-02 04:59:43'),
(26, 1, 2, '2025-10-02 04:59:43'),
(27, 1, 3, '2025-10-02 04:59:43'),
(28, 1, 4, '2025-10-02 04:59:43'),
(29, 1, 5, '2025-10-02 04:59:43'),
(32, 2, 26, '2025-10-02 04:59:43'),
(33, 2, 15, '2025-10-02 04:59:43'),
(34, 2, 12, '2025-10-02 04:59:43'),
(35, 2, 14, '2025-10-02 04:59:43'),
(36, 2, 13, '2025-10-02 04:59:43'),
(37, 2, 11, '2025-10-02 04:59:43'),
(38, 2, 20, '2025-10-02 04:59:43'),
(39, 2, 22, '2025-10-02 04:59:43'),
(40, 2, 21, '2025-10-02 04:59:43'),
(41, 2, 23, '2025-10-02 04:59:43'),
(42, 2, 19, '2025-10-02 04:59:43'),
(43, 2, 18, '2025-10-02 04:59:43'),
(44, 2, 17, '2025-10-02 04:59:43'),
(45, 2, 16, '2025-10-02 04:59:43'),
(46, 2, 25, '2025-10-02 04:59:43'),
(47, 2, 24, '2025-10-02 04:59:43'),
(48, 2, 7, '2025-10-02 04:59:43'),
(49, 2, 8, '2025-10-02 04:59:43'),
(50, 2, 10, '2025-10-02 04:59:43'),
(51, 2, 6, '2025-10-02 04:59:43'),
(52, 2, 28, '2025-10-02 04:59:43'),
(53, 2, 27, '2025-10-02 04:59:43'),
(54, 2, 2, '2025-10-02 04:59:43'),
(55, 2, 4, '2025-10-02 04:59:43'),
(56, 2, 3, '2025-10-02 04:59:43'),
(57, 2, 5, '2025-10-02 04:59:43'),
(58, 2, 1, '2025-10-02 04:59:43'),
(63, 3, 11, '2025-10-02 04:59:43'),
(64, 3, 12, '2025-10-02 04:59:43'),
(65, 3, 13, '2025-10-02 04:59:43'),
(66, 3, 15, '2025-10-02 04:59:43'),
(67, 3, 16, '2025-10-02 04:59:43'),
(68, 3, 17, '2025-10-02 04:59:43'),
(69, 3, 18, '2025-10-02 04:59:43'),
(70, 3, 19, '2025-10-02 04:59:43'),
(71, 3, 20, '2025-10-02 04:59:43'),
(72, 3, 21, '2025-10-02 04:59:43'),
(73, 3, 23, '2025-10-02 04:59:43'),
(74, 3, 24, '2025-10-02 04:59:43'),
(75, 3, 25, '2025-10-02 04:59:43'),
(76, 3, 26, '2025-10-02 04:59:43'),
(110, 4, 15, '2025-10-12 20:41:10'),
(111, 4, 14, '2025-10-12 20:41:10'),
(112, 4, 13, '2025-10-12 20:41:10'),
(113, 4, 11, '2025-10-12 20:41:10'),
(114, 4, 20, '2025-10-12 20:41:10'),
(115, 4, 22, '2025-10-12 20:41:10'),
(116, 4, 21, '2025-10-12 20:41:10'),
(117, 4, 23, '2025-10-12 20:41:10'),
(118, 4, 19, '2025-10-12 20:41:10'),
(119, 4, 24, '2025-10-12 20:41:10');

-- --------------------------------------------------------

--
-- Table structure for table `seo_settings`
--

CREATE TABLE `seo_settings` (
  `id` int(11) NOT NULL,
  `page_key` varchar(100) NOT NULL COMMENT 'Unique page identifier matching frontend route (e.g. home, about-us)',
  `page_name` varchar(255) NOT NULL COMMENT 'Human-readable display name shown in the Admin UI',
  `meta_title` varchar(255) DEFAULT NULL COMMENT 'HTML <title> / og:title value',
  `meta_description` text DEFAULT NULL COMMENT 'Meta description (max ~160 chars recommended)',
  `meta_keywords` varchar(500) DEFAULT NULL COMMENT 'Comma-separated keywords',
  `og_title` varchar(255) DEFAULT NULL COMMENT 'Open Graph title override (falls back to meta_title)',
  `og_description` text DEFAULT NULL COMMENT 'Open Graph description override (falls back to meta_description)',
  `robots` varchar(100) DEFAULT 'index, follow' COMMENT 'Robots meta directive',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Stores per-page SEO metadata for the Rondo Sports frontend';

--
-- Dumping data for table `seo_settings`
--

INSERT INTO `seo_settings` (`id`, `page_key`, `page_name`, `meta_title`, `meta_description`, `meta_keywords`, `og_title`, `og_description`, `robots`, `created_at`, `updated_at`) VALUES
(1, 'home', 'Home Page', 'Rondo Sports Tickets - Your Gateway to Live Sports', 'Book premium sports tickets for football, Formula 1, rugby, tennis and more with Rondo Sports Tickets. Hospitality packages and exclusive seating available.', 'sports tickets, football tickets, Formula 1 tickets, rugby tickets, tennis tickets, live sports, hospitality packages', 'Rondo Sports Tickets - Your Gateway to Live Sports', 'Book premium sports tickets for football, Formula 1, rugby, tennis and more with Rondo Sports Tickets.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18'),
(2, 'about-us', 'About Us', 'About Rondo Sports Tickets - Who We Are', 'Learn about Rondo Sports Tickets, our mission, values and commitment to delivering world-class live sports ticketing experiences.', 'about rondo sports, sports ticketing company, who we are', 'About Rondo Sports Tickets', 'Learn about Rondo Sports Tickets, our mission and commitment to live sports experiences.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18'),
(3, 'faq', 'FAQ', 'Frequently Asked Questions - Rondo Sports Tickets', 'Find answers to common questions about booking sports tickets, payment methods, refund policy and hospitality packages at Rondo Sports Tickets.', 'FAQ, sports tickets FAQ, booking questions, refund policy, help', 'Frequently Asked Questions - Rondo Sports Tickets', 'Get answers to your questions about booking, payments, refunds and hospitality at Rondo Sports Tickets.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18'),
(4, 'contact-us', 'Contact Us', 'Contact Us - Rondo Sports Tickets', 'Get in touch with the Rondo Sports Tickets team for booking support, partnership enquiries or general questions.', 'contact rondo sports, sports ticket support, customer service', 'Contact Rondo Sports Tickets', 'Get in touch with Rondo Sports Tickets for support, partnerships or general enquiries.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18'),
(5, 'privacy-policy', 'Privacy Policy', 'Privacy Policy - Rondo Sports Tickets', 'Read the Rondo Sports Tickets privacy policy to understand how we collect, use and protect your personal data.', 'privacy policy, data protection, GDPR, personal data', 'Privacy Policy - Rondo Sports Tickets', 'Read our privacy policy to understand how Rondo Sports Tickets handles your personal data.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18'),
(6, 'terms-conditions', 'Terms & Conditions', 'Terms & Conditions - Rondo Sports Tickets', 'Review the terms and conditions for purchasing sports tickets through Rondo Sports Tickets, including booking, cancellation and refund policies.', 'terms and conditions, booking terms, cancellation policy, refund terms', 'Terms & Conditions - Rondo Sports Tickets', 'Review the terms and conditions for buying sports tickets through Rondo Sports Tickets.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18'),
(7, 'sports', 'All Sports', 'All Sports - Browse Every Sport | Rondo Sports Tickets', 'Explore all sports categories available at Rondo Sports Tickets. Find tickets for football, Formula 1, rugby, tennis, golf and many more.', 'all sports, sports categories, football, Formula 1, rugby, tennis, golf, tickets', 'All Sports - Rondo Sports Tickets', 'Explore all sports categories and find tickets for your favourite sport at Rondo Sports Tickets.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18'),
(8, 'teams', 'Teams', 'Sports Teams - Rondo Sports Tickets', 'Browse sports teams and find upcoming events and ticket availability for your favourite team at Rondo Sports Tickets.', 'sports teams, team tickets, football teams, rugby teams', 'Sports Teams - Rondo Sports Tickets', 'Browse sports teams and find event tickets for your favourite team.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18'),
(9, 'events', 'Events', 'Upcoming Sports Events - Rondo Sports Tickets', 'Browse all upcoming sports events and book your tickets online. Live sports experiences for football, Formula 1, rugby, tennis and more.', 'sports events, upcoming events, live sports, event tickets', 'Upcoming Sports Events - Rondo Sports Tickets', 'Browse and book tickets for all upcoming sports events at Rondo Sports Tickets.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18'),
(10, 'event-tickets', 'Event Tickets (Default)', 'Event Tickets - Rondo Sports Tickets', 'Book your tickets for this live sports event. Premium seating, hospitality packages and exclusive access available through Rondo Sports Tickets.', 'event tickets, sports tickets, live event, premium seating', 'Event Tickets - Rondo Sports Tickets', 'Book your tickets for this live sports event with Rondo Sports Tickets.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18'),
(11, 'tournaments', 'Tournaments (Default)', 'Tournament Events - Rondo Sports Tickets', 'Explore all events in this tournament and book your tickets through Rondo Sports Tickets.', 'tournament tickets, sports tournament, events', 'Tournament Events - Rondo Sports Tickets', 'Explore and book tickets for all events in this tournament.', 'index, follow', '2026-05-17 13:03:18', '2026-05-17 13:03:18');

-- --------------------------------------------------------

--
-- Table structure for table `stripe_webhook_events`
--

CREATE TABLE `stripe_webhook_events` (
  `event_id` varchar(255) NOT NULL,
  `event_type` varchar(128) NOT NULL,
  `processed_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `system_settings`
--

CREATE TABLE `system_settings` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `setting_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Unique setting identifier',
  `setting_value` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Setting value (JSON for complex data)',
  `setting_type` enum('string','number','boolean','json','encrypted') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'string' COMMENT 'Data type of setting',
  `category` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'general' COMMENT 'Setting category for organization',
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Human-readable description',
  `is_public` tinyint(1) NOT NULL DEFAULT 0 COMMENT 'Whether setting can be accessed by frontend',
  `validation_rules` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Validation rules for the setting',
  `default_value` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Default value for the setting',
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who last updated',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `system_settings`
--

INSERT INTO `system_settings` (`id`, `setting_key`, `setting_value`, `setting_type`, `category`, `description`, `is_public`, `validation_rules`, `default_value`, `updated_by`, `created_at`, `updated_at`) VALUES
(1, 'site_name', 'Rondo Sports Admin', 'string', 'general', 'Application name displayed in admin panel', 1, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(2, 'site_url', 'https://admin.rondosportstickets.com', 'string', 'general', 'Admin panel URL for email links and notifications', 1, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(3, 'timezone', 'UTC', 'string', 'general', 'Default system timezone for all timestamps', 1, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(4, 'date_format', 'Y-m-d H:i:s', 'string', 'general', 'Default date format for display', 1, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(5, 'currency', 'USD', 'string', 'financial', 'Default currency for all monetary values', 1, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(6, 'currency_symbol', '$', 'string', 'financial', 'Currency symbol for display', 1, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(7, 'max_refund_days', '30', 'number', 'financial', 'Maximum days after booking for refund requests', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(8, 'auto_approve_refunds_under', '100.00', 'number', 'financial', 'Auto-approve refunds under this amount in USD', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(9, 'processing_fee_percentage', '5.0', 'number', 'financial', 'Processing fee percentage for refunds', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(10, 'email_notifications_enabled', 'true', 'boolean', 'notifications', 'Enable email notifications system-wide', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(11, 'sms_notifications_enabled', 'false', 'boolean', 'notifications', 'Enable SMS notifications (requires provider setup)', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(12, 'maintenance_mode', 'false', 'boolean', 'system', 'Enable maintenance mode for system updates', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(13, 'session_timeout_minutes', '480', 'number', 'security', 'Admin session timeout in minutes (8 hours)', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(14, 'max_login_attempts', '5', 'number', 'security', 'Maximum failed login attempts before account lock', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(15, 'account_lockout_minutes', '30', 'number', 'security', 'Account lockout duration in minutes', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(16, 'password_min_length', '8', 'number', 'security', 'Minimum password length for admin accounts', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(17, 'require_password_change_days', '90', 'number', 'security', 'Require password change every N days (0 to disable)', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(18, 'backup_retention_days', '30', 'number', 'system', 'Database backup retention period in days', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(19, 'log_retention_days', '365', 'number', 'system', 'Activity log retention period in days', 0, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(20, 'items_per_page', '25', 'number', 'ui', 'Default items per page in admin lists', 1, NULL, NULL, NULL, '2025-10-01 12:39:22', '2025-10-01 12:39:22'),
(21, 'football_visible_tournaments', '[\"serie-a__ita\",\"ligue-1__fra\",\"premier-league__gbr\",\"scottish-premiership__gbr\",\"la-liga__esp\",\"bundesliga__deu\",\"europa-league__world\",\"champions-league__world\"]', 'json', 'display', 'JSON array of football tournament IDs to display in the main navigation menu. An empty array means all tournaments with available events are shown (default behaviour).', 1, NULL, '[]', 3, '2026-04-20 08:25:15', '2026-09-28 08:15:23'),
(22, 'excluded_teams', '{\"f306f395644a42e09821253d13637d70_trn\":[\"6c489b0f14924cc780bbd796cce829e0_tms\",\"5379b404a4ac41e6ad056f57d4b6f509_tms\"],\"serie-a__ita\":[\"vnz__ita\",\"frosinone__ita\",\"mon__ita\"],\"premier-league__gbr\":[\"hull-city__gbr\",\"whu__gbr\"],\"la-liga__esp\":[\"alv__esp\",\"elc__esp\",\"lvt__esp\",\"racing-de-santander__esp\"],\"ligue-1__fra\":[\"paris-fc__fra\",\"strasbourg__fra\",\"stade-brestois-29__fra\",\"angers__fra\",\"toulouse__fra\",\"estac-troyes__fra\",\"auxerre__fra\",\"le-mans-fc__fra\",\"lorient__fra\"],\"bundesliga__deu\":[\"fc-augsburg__deu\",\"fsv-mainz-05__deu\",\"sc-freiburg__deu\",\"kolde__deu\",\"sv-elversberg__deu\",\"hamburger-sv__deu\",\"sc-paderborn-07__deu\"],\"champions-league__world\":[\"viking__nor\",\"feyenoord__nld\",\"stuat__aut\"],\"europa-league__world\":[\"anderlecht__bel\",\"rangers__gbr\",\"st-truiden__bel\",\"stuat__aut\"]}', 'json', 'display', 'JSON object mapping tournament IDs to arrays of team IDs that should be hidden from that tournament listing. An empty object means no teams are excluded (default behaviour). Example: {\"tournament_id_1\": [\"team_id_a\", \"team_id_b\"]}', 1, NULL, '{}', 3, '2026-04-20 08:25:15', '2026-09-28 09:12:32'),
(23, 'other_sports_visible', '[\"nfl\",\"nba\",\"cricket\",\"boxing\",\"darts\",\"horseracing\"]', 'json', 'display', 'JSON array of sport IDs to display in the Other Sports dropdown menu. An empty array means all available sports (excluding fixed main-menu sports) are shown (default behaviour).', 1, NULL, '[]', 3, '2026-04-20 08:25:15', '2026-05-18 11:50:37'),
(34, 'site_header_logo_url', 'https://api.rondosportstickets.com/images/branding/header-logo-1779256079.png', 'string', 'branding', 'URL to the header logo image displayed in the site navigation bar. Leave empty to use the default static asset.', 1, NULL, '', 3, '2026-05-20 05:20:15', '2026-05-20 05:47:59'),
(35, 'site_footer_logo_url', 'https://api.rondosportstickets.com/images/branding/footer-logo-1779256086.png', 'string', 'branding', 'URL to the footer logo image displayed in the site footer. Leave empty to use the default static asset.', 1, NULL, '', 3, '2026-05-20 05:20:15', '2026-05-20 05:48:06'),
(36, 'site_favicon_url', 'https://api.rondosportstickets.com/images/branding/favicon-1779256093.png', 'string', 'branding', 'URL to the favicon image used in browser tabs. Leave empty to use the default static asset.', 1, NULL, '', 3, '2026-05-20 05:20:15', '2026-05-20 05:48:13'),
(43, 'active_season', '26/27', 'string', 'display', 'The active season to display in navigation menus (e.g., \"26/27\"). If empty, the system will calculate the season based on the current date. This allows early publication of upcoming seasons before the traditional season start date.', 1, NULL, '', 3, '2026-06-16 01:40:14', '2026-06-18 10:09:50');

-- --------------------------------------------------------

--
-- Table structure for table `team_credentials`
--

CREATE TABLE `team_credentials` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `sport_type` enum('soccer') NOT NULL DEFAULT 'soccer' COMMENT 'Sport type - currently only soccer',
  `tournament_id` varchar(100) DEFAULT NULL COMMENT 'External API tournament identifier (reference only, not used for uniqueness)',
  `team_id` varchar(100) NOT NULL COMMENT 'External API team identifier',
  `team_name` varchar(255) DEFAULT NULL COMMENT 'Team name from API for reference',
  `tournament_name` varchar(255) DEFAULT NULL COMMENT 'Tournament name from API for reference',
  `short_description` text DEFAULT NULL COMMENT 'Admin-provided team description',
  `logo_filename` varchar(255) DEFAULT NULL COMMENT 'Team logo filename',
  `banner_filename` varchar(255) DEFAULT NULL COMMENT 'Team banner filename',
  `logo_url` varchar(500) DEFAULT NULL COMMENT 'Full URL to logo image',
  `banner_url` varchar(500) DEFAULT NULL COMMENT 'Full URL to banner image',
  `status` enum('active','inactive') NOT NULL DEFAULT 'active' COMMENT 'Record status',
  `is_featured` tinyint(1) NOT NULL DEFAULT 0 COMMENT 'Featured team flag (0=not featured, 1=featured)',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who created this record',
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin who last updated this record',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Team credentials and media assets';

--
-- Dumping data for table `team_credentials`
--

INSERT INTO `team_credentials` (`id`, `sport_type`, `tournament_id`, `team_id`, `team_name`, `tournament_name`, `short_description`, `logo_filename`, `banner_filename`, `logo_url`, `banner_url`, `status`, `is_featured`, `created_by`, `updated_by`, `created_at`, `updated_at`) VALUES
(16, 'soccer', 'f306f395644a42e09821253d13637d70_trn', '7841dbb553b74476b9236a92f56f27e9_tms', 'Liverpool FC', 'Premier League', 'Liverpool Football Club is a professional football club based in Liverpool, England. The club competes in the Premier League, the top tier of English football. Founded in 1892, the club joined the Football League the following year and has played its home games at Anfield since its formation.', '7841dbb553b74476b9236a92f56f27e9_tms_logo.png', '7841dbb553b74476b9236a92f56f27e9_tms_banner.jpg', '/images/team/logo/7841dbb553b74476b9236a92f56f27e9_tms_logo.png', '/images/team/banner/7841dbb553b74476b9236a92f56f27e9_tms_banner.jpg', 'active', 1, 3, 3, '2025-10-15 19:07:29', '2026-06-17 06:53:29'),
(17, 'soccer', 'f306f395644a42e09821253d13637d70_trn', 'dfb44529188449dcb4261cd7de773d6c_tms', 'West Ham United', 'Premier League', 'West Ham United Football Club is a professional football club based in Stratford, East London, England. The club competes in the Premier League, the top tier of English football. The club plays at the London Stadium, having moved from their former home, the Boleyn Ground, in 2016.', 'dfb44529188449dcb4261cd7de773d6c_tms_logo.png', 'dfb44529188449dcb4261cd7de773d6c_tms_banner.png', '/images/team/logo/dfb44529188449dcb4261cd7de773d6c_tms_logo.png', '/images/team/banner/dfb44529188449dcb4261cd7de773d6c_tms_banner.png', 'active', 0, 3, 3, '2025-10-21 07:05:00', '2026-06-17 06:53:29'),
(18, 'soccer', 'f306f395644a42e09821253d13637d70_trn', '6aa902ed038b4e64b3905372a943c614_tms', 'Manchester United', 'Premier League', 'Manchester United Football Club, commonly referred to as Man United or simply United, is a professional football club based in Old Trafford, Greater Manchester, England. They compete in the Premier League, the top tier of English', '6aa902ed038b4e64b3905372a943c614_tms_logo.png', '6aa902ed038b4e64b3905372a943c614_tms_banner.png', '/images/team/logo/6aa902ed038b4e64b3905372a943c614_tms_logo.png', '/images/team/banner/6aa902ed038b4e64b3905372a943c614_tms_banner.png', 'active', 1, 3, 3, '2025-10-21 07:06:00', '2026-06-17 06:53:29'),
(19, 'soccer', 'f306f395644a42e09821253d13637d70_trn', '3eae14a18975444a8af9d35f4e978f0e_tms', 'Arsenal FC', 'Premier League', 'The Arsenal Football Club is a professional football club based in Islington, North London, England. They compete in the Premier League, the top tier of English football. In domestic football, Arsenal have won 13 league titles (including one unbeaten title), a record 14 FA Cups, 2 League Cups, 17 FA Community Shields and a Football League Centenary Trophy.', '3eae14a18975444a8af9d35f4e978f0e_tms_logo.png', '3eae14a18975444a8af9d35f4e978f0e_tms_banner.jpg', '/images/team/logo/3eae14a18975444a8af9d35f4e978f0e_tms_logo.png', '/images/team/banner/3eae14a18975444a8af9d35f4e978f0e_tms_banner.jpg', 'active', 1, 3, 3, '2025-11-19 09:22:53', '2026-06-17 06:53:29'),
(20, 'soccer', '7a1ab967321244759f91645f40e4249d_trn', '020d76ffbffe41e19e95be8bdc8e599c_tms', 'Bayern München', 'Bundesliga', 'FC Bayern Munich is Germany’s most successful football club, known for its dominant performances in the Bundesliga and strong presence in European competitions. Based in Munich, the club has a rich history, world-class talent, and a culture built on excellence, discipline, and winning mentality.', '020d76ffbffe41e19e95be8bdc8e599c_tms_logo.png', '020d76ffbffe41e19e95be8bdc8e599c_tms_banner.jpg', '/images/team/logo/020d76ffbffe41e19e95be8bdc8e599c_tms_logo.png', '/images/team/banner/020d76ffbffe41e19e95be8bdc8e599c_tms_banner.jpg', 'active', 1, 3, 3, '2025-11-19 09:26:11', '2026-06-17 06:53:29'),
(21, 'soccer', 'f306f395644a42e09821253d13637d70_trn', '4e73121fb55e4fe482f3a0580568e763_tms', 'Tottenham Hotspur', 'Premier League', 'Tottenham Hotspur is a Premier League club based in North London, known for its attacking style, passionate fan base, and iconic home ground, the Tottenham Hotspur Stadium. The club has a strong history, competitive spirit, and a reputation for developing exciting talent.', '4e73121fb55e4fe482f3a0580568e763_tms_logo.png', '4e73121fb55e4fe482f3a0580568e763_tms_banner.jpg', '/images/team/logo/4e73121fb55e4fe482f3a0580568e763_tms_logo.png', '/images/team/banner/4e73121fb55e4fe482f3a0580568e763_tms_banner.jpg', 'active', 0, 3, 3, '2025-11-19 09:28:45', '2026-06-17 06:53:29'),
(22, 'soccer', 'f306f395644a42e09821253d13637d70_trn', 'dc35d8bfcf8e4fccbc649a2cb6a934a5_tms', 'Chelsea FC', 'Premier League', 'Chelsea FC - Founded in 1905 and based in Fulham, London, Chelsea (nicknamed The Blues) play their home games at Stamford Bridge. They have won 6 English top-flight titles, 8 FA Cups, 5 League Cups, and 4 Community Shields. In Europe, they’ve won the UEFA Champions League twice (2012, 2021), Europa League twice (2013, 2019), Cup Winners’ Cup twice, Super Cup twice, and in 2025 became the first club to win all four major UEFA men’s competitions by winning the Conference League.', 'dc35d8bfcf8e4fccbc649a2cb6a934a5_tms_logo.png', 'dc35d8bfcf8e4fccbc649a2cb6a934a5_tms_banner.jpg', '/images/team/logo/dc35d8bfcf8e4fccbc649a2cb6a934a5_tms_logo.png', '/images/team/banner/dc35d8bfcf8e4fccbc649a2cb6a934a5_tms_banner.jpg', 'active', 1, 3, 3, '2025-11-19 09:32:34', '2026-06-17 06:53:29'),
(23, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', 'bcc4503a040649c8819ffb580972dff7_tms', 'Napoli', 'Serie A', 'SSC Napoli — Based in Naples, Italy, Napoli was founded in 1926. They play at the Stadio Diego Armando Maradona. Napoli has won 4 Serie A titles, 6 Coppa Italia, 2 Supercoppa Italiana, and 1 UEFA Cup. They are the 2024–25 Serie A champions, under coach Antonio Conte.', 'bcc4503a040649c8819ffb580972dff7_tms_logo.png', 'bcc4503a040649c8819ffb580972dff7_tms_banner.jpg', '/images/team/logo/bcc4503a040649c8819ffb580972dff7_tms_logo.png', '/images/team/banner/bcc4503a040649c8819ffb580972dff7_tms_banner.jpg', 'active', 0, 3, 3, '2025-11-19 09:34:32', '2026-06-17 06:53:29'),
(24, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', '03feddd0824543998013b5e464473bbc_tms', 'FC Barcelona', 'La Liga', 'FC Barcelona — Founded in 1899 by Joan Gamper, Barça is a Catalan club known for its attractive, possession‑based football. It plays at the historic Camp Nou. Barcelona has won 28 La Liga titles, multiple Copa del Reys, and five UEFA Champions League trophies. The club embodies Catalan identity and carries the motto “Més que un club” (More than a club).', '03feddd0824543998013b5e464473bbc_tms_logo.png', '03feddd0824543998013b5e464473bbc_tms_banner.jpg', '/images/team/logo/03feddd0824543998013b5e464473bbc_tms_logo.png', '/images/team/banner/03feddd0824543998013b5e464473bbc_tms_banner.jpg', 'active', 1, 3, 3, '2025-11-19 09:36:12', '2026-06-17 06:53:29'),
(25, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', 'e9ff0821449445c7a55b06ffadeaed12_tms', 'Real Madrid', 'La Liga', 'Real Madrid CF - Founded in 1902 and based in Madrid, Spain, Real Madrid is one of the most successful clubs in world football. They’ve won a record 36 La Liga titles and 15 UEFA Champions League trophies. Known as “Los Blancos” for their iconic white kit, the club has a rich history with legends like Di Stéfano, Puskás, and Zidane.', 'e9ff0821449445c7a55b06ffadeaed12_tms_logo.png', 'e9ff0821449445c7a55b06ffadeaed12_tms_banner.jpg', '/images/team/logo/e9ff0821449445c7a55b06ffadeaed12_tms_logo.png', '/images/team/banner/e9ff0821449445c7a55b06ffadeaed12_tms_banner.jpg', 'active', 1, 3, 3, '2025-11-19 09:37:43', '2026-06-17 06:53:29'),
(26, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', 'a68f47efed3840bfa7b75b3d4fc085a4_tms', 'Internazionale', 'Serie A', 'Inter Milan (FC Internazionale Milano) - Founded in 1908, Inter is a major Italian club based in Milan. They’ve won 20 Serie A titles, 9 Coppa Italia, 8 Supercoppa Italiana, 3 UEFA Champions Leagues (including a 2010 treble), 3 UEFA Cups, 2 Intercontinental Cups, and a FIFA Club World Cup. They play home games at the legendary San Siro, shared with AC Milan.', 'a68f47efed3840bfa7b75b3d4fc085a4_tms_logo.png', 'a68f47efed3840bfa7b75b3d4fc085a4_tms_banner.jpg', '/images/team/logo/a68f47efed3840bfa7b75b3d4fc085a4_tms_logo.png', '/images/team/banner/a68f47efed3840bfa7b75b3d4fc085a4_tms_banner.jpg', 'active', 0, 3, 3, '2025-11-19 09:41:56', '2026-06-17 06:53:29'),
(27, 'soccer', 'f306f395644a42e09821253d13637d70_trn', 'e7909bcf4a53463685719bdd4f6e8d28_tms', 'Fulham', 'Premier League', NULL, 'e7909bcf4a53463685719bdd4f6e8d28_tms_logo.png', NULL, '/images/team/logo/e7909bcf4a53463685719bdd4f6e8d28_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 14:22:01', '2026-06-17 06:53:29'),
(28, 'soccer', 'f306f395644a42e09821253d13637d70_trn', '08a14e774b1545788e162b86db6f1e21_tms', 'Manchester City', 'Premier League', NULL, '08a14e774b1545788e162b86db6f1e21_tms_logo.png', '08a14e774b1545788e162b86db6f1e21_tms_banner.png', '/images/team/logo/08a14e774b1545788e162b86db6f1e21_tms_logo.png', '/images/team/banner/08a14e774b1545788e162b86db6f1e21_tms_banner.png', 'active', 0, 3, 3, '2025-12-03 14:31:20', '2026-06-17 06:53:29'),
(29, 'soccer', 'f306f395644a42e09821253d13637d70_trn', '63fc769246484161bd6d11cf86e4cf1b_tms', 'Crystal Palace', 'Premier League', NULL, '63fc769246484161bd6d11cf86e4cf1b_tms_logo.png', NULL, '/images/team/logo/63fc769246484161bd6d11cf86e4cf1b_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 14:33:12', '2026-06-17 06:53:29'),
(30, 'soccer', 'f306f395644a42e09821253d13637d70_trn', '3425d6a489f747fc886627e569b437ec_tms', 'Newcastle United', 'Premier League', NULL, '3425d6a489f747fc886627e569b437ec_tms_logo.png', '3425d6a489f747fc886627e569b437ec_tms_banner.png', '/images/team/logo/3425d6a489f747fc886627e569b437ec_tms_logo.png', '/images/team/banner/3425d6a489f747fc886627e569b437ec_tms_banner.png', 'active', 0, 3, 3, '2025-12-03 14:33:50', '2026-06-17 06:53:29'),
(31, 'soccer', 'f306f395644a42e09821253d13637d70_trn', '134badfc382d40bf8fe9aad5dd08e132_tms', 'Everton FC', 'Premier League', NULL, '134badfc382d40bf8fe9aad5dd08e132_tms_logo.png', NULL, '/images/team/logo/134badfc382d40bf8fe9aad5dd08e132_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 14:34:15', '2026-06-17 06:53:29'),
(33, 'soccer', 'f306f395644a42e09821253d13637d70_trn', 'c97704551a824d6d94c0c3e8c8878684_tms', 'Brighton & Hove Albion', 'Premier League', NULL, 'c97704551a824d6d94c0c3e8c8878684_tms_logo.png', NULL, '/images/team/logo/c97704551a824d6d94c0c3e8c8878684_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 14:43:26', '2026-06-17 06:53:29'),
(34, 'soccer', 'f306f395644a42e09821253d13637d70_trn', 'da9ad447d5fa4c5fb2215541b731796e_tms', 'Burnley FC', 'Premier League', NULL, 'da9ad447d5fa4c5fb2215541b731796e_tms_logo.png', NULL, '/images/team/logo/da9ad447d5fa4c5fb2215541b731796e_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 14:43:59', '2026-06-17 06:53:29'),
(35, 'soccer', 'f306f395644a42e09821253d13637d70_trn', '2543e4be6d7642b9a4d8336d78d68336_tms', 'AFC Bournemouth', 'Premier League', NULL, '2543e4be6d7642b9a4d8336d78d68336_tms_logo.png', NULL, '/images/team/logo/2543e4be6d7642b9a4d8336d78d68336_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 14:44:15', '2026-06-17 06:53:29'),
(37, 'soccer', 'f306f395644a42e09821253d13637d70_trn', 'beeb67e5b38e4453b4a7ad133f607cc8_tms', 'Sunderland', 'Premier League', NULL, 'beeb67e5b38e4453b4a7ad133f607cc8_tms_logo.png', NULL, '/images/team/logo/beeb67e5b38e4453b4a7ad133f607cc8_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 14:51:23', '2026-06-17 06:53:29'),
(39, 'soccer', 'f306f395644a42e09821253d13637d70_trn', 'fdcc26185eff4b439b008fc42243c605_tms', 'Brentford', 'Premier League', NULL, 'fdcc26185eff4b439b008fc42243c605_tms_logo.png', NULL, '/images/team/logo/fdcc26185eff4b439b008fc42243c605_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 14:52:09', '2026-06-17 06:53:29'),
(40, 'soccer', 'f306f395644a42e09821253d13637d70_trn', '0b9849de27c84ad0bd1f388a3691e2d3_tms', 'Leeds United', 'Premier League', NULL, '0b9849de27c84ad0bd1f388a3691e2d3_tms_logo.png', NULL, '/images/team/logo/0b9849de27c84ad0bd1f388a3691e2d3_tms_logo.png', NULL, 'active', 1, 3, 3, '2025-12-03 15:43:21', '2026-06-17 06:53:29'),
(42, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', 'd4950bae396e42dd86db42d6dc6d3c2c_tms', 'Lazio Roma', 'Serie A', NULL, 'd4950bae396e42dd86db42d6dc6d3c2c_tms_logo.png', NULL, '/images/team/logo/d4950bae396e42dd86db42d6dc6d3c2c_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 15:52:11', '2026-06-17 06:53:29'),
(44, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', '0a6d01abdc9a41a0b602f2dccff192a1_tms', 'Fiorentina', 'Serie A', NULL, '0a6d01abdc9a41a0b602f2dccff192a1_tms_logo.png', NULL, '/images/team/logo/0a6d01abdc9a41a0b602f2dccff192a1_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 15:53:10', '2026-06-17 06:53:29'),
(45, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', '08f657fc5f9c441481442467d9cff2a3_tms', 'AC Milan', 'Serie A', NULL, '08f657fc5f9c441481442467d9cff2a3_tms_logo.png', NULL, '/images/team/logo/08f657fc5f9c441481442467d9cff2a3_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 15:53:41', '2026-06-17 06:53:29'),
(46, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', '7c272899901942f2bf73a38fcacb80d9_tms', 'Atalanta', 'Serie A', NULL, '7c272899901942f2bf73a38fcacb80d9_tms_logo.png', NULL, '/images/team/logo/7c272899901942f2bf73a38fcacb80d9_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 15:56:29', '2026-06-17 06:53:29'),
(47, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', 'df06e68047a04f87b77b176010b87da4_tms', 'Genoa', 'Serie A', NULL, 'df06e68047a04f87b77b176010b87da4_tms_logo.png', NULL, '/images/team/logo/df06e68047a04f87b77b176010b87da4_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 15:56:55', '2026-06-17 06:53:29'),
(49, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', '5278572635e649e28782df0fa61a27cf_tms', 'Torino', 'Serie A', NULL, '5278572635e649e28782df0fa61a27cf_tms_logo.png', NULL, '/images/team/logo/5278572635e649e28782df0fa61a27cf_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 15:57:34', '2026-06-17 06:53:29'),
(50, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', 'e0fdbd28abb24a3382ae55fec660d8be_tms', 'Parma', 'Serie A', NULL, 'e0fdbd28abb24a3382ae55fec660d8be_tms_logo.png', NULL, '/images/team/logo/e0fdbd28abb24a3382ae55fec660d8be_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 15:57:55', '2026-06-17 06:53:29'),
(51, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', 'c3ff79914a2947719ae586f65374736e_tms', 'Pisa', 'Serie A', NULL, 'c3ff79914a2947719ae586f65374736e_tms_logo.png', NULL, '/images/team/logo/c3ff79914a2947719ae586f65374736e_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 16:05:29', '2026-06-17 06:53:29'),
(52, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', '3962b01e050c46728897eb68dffc631c_tms', 'Lecce', 'Serie A', NULL, '3962b01e050c46728897eb68dffc631c_tms_logo.png', NULL, '/images/team/logo/3962b01e050c46728897eb68dffc631c_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-03 16:05:48', '2026-06-17 06:53:29'),
(53, 'soccer', '81f8ed0b51fc4730b857aa06082013ca_trn', '9f9f0466c48a43b48cd3ddd5fa38405b_tms', 'FC Volendam', 'Eredivisie', NULL, '9f9f0466c48a43b48cd3ddd5fa38405b_tms_logo.png', NULL, '/images/team/logo/9f9f0466c48a43b48cd3ddd5fa38405b_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:24:05', '2026-06-17 06:53:29'),
(54, 'soccer', '81f8ed0b51fc4730b857aa06082013ca_trn', 'ae6f1c727d114dea9aad758d268fc049_tms', 'Ajax', 'Eredivisie', NULL, 'ae6f1c727d114dea9aad758d268fc049_tms_logo.png', NULL, '/images/team/logo/ae6f1c727d114dea9aad758d268fc049_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:26:39', '2026-06-17 06:53:29'),
(55, 'soccer', '81f8ed0b51fc4730b857aa06082013ca_trn', '42ad0e6bdea544c3bae386ba38b6e5ca_tms', 'PSV Eindhoven', 'Eredivisie', NULL, '42ad0e6bdea544c3bae386ba38b6e5ca_tms_logo.png', '42ad0e6bdea544c3bae386ba38b6e5ca_tms_banner.png', '/images/team/logo/42ad0e6bdea544c3bae386ba38b6e5ca_tms_logo.png', '/images/team/banner/42ad0e6bdea544c3bae386ba38b6e5ca_tms_banner.png', 'active', 0, 3, 3, '2025-12-11 12:27:27', '2026-06-17 06:53:29'),
(56, 'soccer', '81f8ed0b51fc4730b857aa06082013ca_trn', '56c96f16091d4ad193bb322902740209_tms', 'FC Utrecht', 'Eredivisie', NULL, '56c96f16091d4ad193bb322902740209_tms_logo.png', NULL, '/images/team/logo/56c96f16091d4ad193bb322902740209_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:28:47', '2026-06-17 06:53:29'),
(57, 'soccer', '7a1ab967321244759f91645f40e4249d_trn', 'f5e0f233e91e499fa31a4014fd4f57c4_tms', 'Werder Bremen', 'Bundesliga', NULL, 'f5e0f233e91e499fa31a4014fd4f57c4_tms_logo.png', NULL, '/images/team/logo/f5e0f233e91e499fa31a4014fd4f57c4_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:40:07', '2026-06-17 06:53:29'),
(59, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', '7c1adff47e4c4f87ad8dd0d9cb10857c_tms', 'Sevilla FC', 'La Liga', NULL, '7c1adff47e4c4f87ad8dd0d9cb10857c_tms_logo.png', NULL, '/images/team/logo/7c1adff47e4c4f87ad8dd0d9cb10857c_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:44:51', '2026-06-17 06:53:29'),
(60, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', 'ef8f8efefd4a48828b16653917ccb58a_tms', 'Real Sociedad', 'La Liga', NULL, 'ef8f8efefd4a48828b16653917ccb58a_tms_logo.png', NULL, '/images/team/logo/ef8f8efefd4a48828b16653917ccb58a_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:45:14', '2026-06-17 06:53:29'),
(61, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', 'f7c136fc263945aeb51952cc2f0078bb_tms', 'Girona', 'La Liga', NULL, 'f7c136fc263945aeb51952cc2f0078bb_tms_logo.png', NULL, '/images/team/logo/f7c136fc263945aeb51952cc2f0078bb_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:48:45', '2026-06-17 06:53:29'),
(63, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', '1dc1535e689d44088d2a765cd9b41ca1_tms', 'Villarreal CF', 'La Liga', NULL, '1dc1535e689d44088d2a765cd9b41ca1_tms_logo.png', NULL, '/images/team/logo/1dc1535e689d44088d2a765cd9b41ca1_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:51:07', '2026-06-17 06:53:29'),
(64, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', '158faa1353434ea5b3529a88723e0d5b_tms', 'Valencia CF', 'La Liga', NULL, '158faa1353434ea5b3529a88723e0d5b_tms_logo.png', NULL, '/images/team/logo/158faa1353434ea5b3529a88723e0d5b_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:51:22', '2026-06-17 06:53:29'),
(65, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', '44a01acb6e224bfea756b9c1723c5736_tms', 'Celta de Vigo', 'La Liga', NULL, '44a01acb6e224bfea756b9c1723c5736_tms_logo.png', NULL, '/images/team/logo/44a01acb6e224bfea756b9c1723c5736_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:53:21', '2026-06-17 06:53:29'),
(66, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', '834f22a948f64dbc908c78cf544cc579_tms', 'Osasuna', 'La Liga', NULL, '834f22a948f64dbc908c78cf544cc579_tms_logo.png', NULL, '/images/team/logo/834f22a948f64dbc908c78cf544cc579_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:54:00', '2026-06-17 06:53:29'),
(67, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', '75e4c340d19242038de25cb7cdc36397_tms', 'Oviedo', 'La Liga', NULL, '75e4c340d19242038de25cb7cdc36397_tms_logo.png', NULL, '/images/team/logo/75e4c340d19242038de25cb7cdc36397_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:54:21', '2026-06-17 06:53:29'),
(68, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', 'dcad761952f74d49b73f2a50983b608c_tms', 'Getafe CF', 'La Liga', NULL, 'dcad761952f74d49b73f2a50983b608c_tms_logo.png', NULL, '/images/team/logo/dcad761952f74d49b73f2a50983b608c_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:55:14', '2026-06-17 06:53:29'),
(69, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', '4352c2e7f19b47d9abd4c069a836d2dc_tms', 'Mallorca', 'La Liga', NULL, '4352c2e7f19b47d9abd4c069a836d2dc_tms_logo.png', NULL, '/images/team/logo/4352c2e7f19b47d9abd4c069a836d2dc_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 12:55:37', '2026-06-17 06:53:29'),
(70, 'soccer', '5f374ac416594690af75d80225e9b766_trn', '35f74db6cac442458d07e4e2e3c69591_tms', 'Olympique Lyonnais', 'Ligue 1', NULL, '35f74db6cac442458d07e4e2e3c69591_tms_logo.png', NULL, '/images/team/logo/35f74db6cac442458d07e4e2e3c69591_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 13:00:33', '2026-06-17 06:53:29'),
(71, 'soccer', '5f374ac416594690af75d80225e9b766_trn', 'e97c9ec8f9844cdfbec822c2dbc7746d_tms', 'Paris Saint-Germain', 'Ligue 1', NULL, 'e97c9ec8f9844cdfbec822c2dbc7746d_tms_logo.png', 'e97c9ec8f9844cdfbec822c2dbc7746d_tms_banner.png', '/images/team/logo/e97c9ec8f9844cdfbec822c2dbc7746d_tms_logo.png', '/images/team/banner/e97c9ec8f9844cdfbec822c2dbc7746d_tms_banner.png', 'active', 0, 3, 3, '2025-12-11 13:00:56', '2026-06-17 06:53:29'),
(72, 'soccer', '5f374ac416594690af75d80225e9b766_trn', '1d694e1daeda43419a30325086695492_tms', 'Olympique de Marseille', 'Ligue 1', NULL, '1d694e1daeda43419a30325086695492_tms_logo.png', NULL, '/images/team/logo/1d694e1daeda43419a30325086695492_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 13:01:11', '2026-06-17 06:53:29'),
(73, 'soccer', '5f374ac416594690af75d80225e9b766_trn', 'a4f086ec1d0849e2a584b7428f02f79a_tms', 'OGC Nice', 'Ligue 1', NULL, 'a4f086ec1d0849e2a584b7428f02f79a_tms_logo.png', NULL, '/images/team/logo/a4f086ec1d0849e2a584b7428f02f79a_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 13:01:26', '2026-06-17 06:53:29'),
(74, 'soccer', '5ff59a93395543bbadc3a91c1559e2e4_trn', 'ae82fd0561ca437db4a56994a9553a56_tms', 'Aberdeen', 'Scottish Premiership', NULL, 'ae82fd0561ca437db4a56994a9553a56_tms_logo.png', NULL, '/images/team/logo/ae82fd0561ca437db4a56994a9553a56_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 14:26:40', '2026-06-17 06:53:29'),
(76, 'soccer', '5ff59a93395543bbadc3a91c1559e2e4_trn', '5379b404a4ac41e6ad056f57d4b6f509_tms', 'Heart of Midlothian FC', 'Scottish Premiership', NULL, '5379b404a4ac41e6ad056f57d4b6f509_tms_logo.png', NULL, '/images/team/logo/5379b404a4ac41e6ad056f57d4b6f509_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 14:27:09', '2026-06-17 06:53:29'),
(77, 'soccer', '5ff59a93395543bbadc3a91c1559e2e4_trn', '7a914b90f3a14fa2a90bf73f99386abb_tms', 'Hibernian FC', 'Scottish Premiership', NULL, '7a914b90f3a14fa2a90bf73f99386abb_tms_logo.png', NULL, '/images/team/logo/7a914b90f3a14fa2a90bf73f99386abb_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 14:27:50', '2026-06-17 06:53:29'),
(78, 'soccer', '7a1ab967321244759f91645f40e4249d_trn', '99c96f16091d4ad193bb322902740209_tms', 'Union Berlin', 'Bundesliga', NULL, '99c96f16091d4ad193bb322902740209_tms_logo.png', NULL, '/images/team/logo/99c96f16091d4ad193bb322902740209_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 14:31:22', '2026-06-17 06:53:29'),
(79, 'soccer', '7a1ab967321244759f91645f40e4249d_trn', '37e84a597cab4a819e1ab4a906553087_tms', 'FC St. Pauli', 'Bundesliga', NULL, '37e84a597cab4a819e1ab4a906553087_tms_logo.png', NULL, '/images/team/logo/37e84a597cab4a819e1ab4a906553087_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 14:32:01', '2026-06-17 06:53:29'),
(80, 'soccer', '7a1ab967321244759f91645f40e4249d_trn', '02dea97445dc4d178970725f2a8b55e6_tms', '1899 Hoffenheim', 'Bundesliga', NULL, '02dea97445dc4d178970725f2a8b55e6_tms_logo.png', NULL, '/images/team/logo/02dea97445dc4d178970725f2a8b55e6_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 14:32:16', '2026-06-17 06:53:29'),
(81, 'soccer', '3fd40c739d1440cdb1530eed99a6792e_trn', '5bc80fcdde424583b968b328ae687408_tms', 'Rapid Vienna', 'Bundesliga AT', NULL, '5bc80fcdde424583b968b328ae687408_tms_logo.png', NULL, '/images/team/logo/5bc80fcdde424583b968b328ae687408_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 14:33:40', '2026-06-17 06:53:29'),
(83, 'soccer', '5786fc712b6f4be5b30fe60573943b2c_trn', '36a7a373d566450ba84d23163dd1791e_tms', 'FC Porto', 'Primeira Liga', NULL, '36a7a373d566450ba84d23163dd1791e_tms_logo.png', NULL, '/images/team/logo/36a7a373d566450ba84d23163dd1791e_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 14:37:41', '2026-06-17 06:53:29'),
(84, 'soccer', '5786fc712b6f4be5b30fe60573943b2c_trn', '1676f0baad3a458a9b4fe29dc964e482_tms', 'Benfica', 'Primeira Liga', NULL, '1676f0baad3a458a9b4fe29dc964e482_tms_logo.png', NULL, '/images/team/logo/1676f0baad3a458a9b4fe29dc964e482_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 14:37:55', '2026-06-17 06:53:29'),
(85, 'soccer', '1d2044770565495fa6c5459b8dcd94b0_trn', '545fc33b2c884bd3a54b165a4feb1855_tms', 'FC Copenhagen', 'Superligaen', NULL, '545fc33b2c884bd3a54b165a4feb1855_tms_logo.png', NULL, '/images/team/logo/545fc33b2c884bd3a54b165a4feb1855_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 14:39:47', '2026-06-17 06:53:29'),
(87, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', '2af57b35eba94e8fa75d1cdb6e6a1e0f_tms', 'RCD Espanyol', 'La Liga', NULL, '2af57b35eba94e8fa75d1cdb6e6a1e0f_tms_logo.png', NULL, '/images/team/logo/2af57b35eba94e8fa75d1cdb6e6a1e0f_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:07:28', '2026-06-17 06:53:29'),
(88, 'soccer', '42407e31113847d3ba90dbae62e7fa65_trn', '6972d435d0cd4086aa8a20a3195560ce_tms', 'Rayo Vallecano', 'La Liga', NULL, '6972d435d0cd4086aa8a20a3195560ce_tms_logo.png', NULL, '/images/team/logo/6972d435d0cd4086aa8a20a3195560ce_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:08:27', '2026-06-17 06:53:29'),
(89, 'soccer', '70aeb1d765344b198c8d65ab0957aa99_trn', '11cfe1382b3345689e62afbfc7f0423a_tms', 'Como 1907', 'Serie A', NULL, '11cfe1382b3345689e62afbfc7f0423a_tms_logo.png', NULL, '/images/team/logo/11cfe1382b3345689e62afbfc7f0423a_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:11:10', '2026-06-17 06:53:29'),
(90, 'soccer', '8f67b171abde42f283dbfbed6b98514f_trn', 'af5bd99ea2f44f8688e4071898bac50b_tms', 'Gent', 'Pro League', NULL, 'af5bd99ea2f44f8688e4071898bac50b_tms_logo.png', NULL, '/images/team/logo/af5bd99ea2f44f8688e4071898bac50b_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:17:04', '2026-06-17 06:53:29'),
(91, 'soccer', '8f67b171abde42f283dbfbed6b98514f_trn', 'b7afa38451ae4c09a8c2bc5e151dd647_tms', 'Antwerp', 'Pro League', NULL, 'b7afa38451ae4c09a8c2bc5e151dd647_tms_logo.png', NULL, '/images/team/logo/b7afa38451ae4c09a8c2bc5e151dd647_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:17:21', '2026-06-17 06:53:29'),
(92, 'soccer', '8f67b171abde42f283dbfbed6b98514f_trn', 'a5d6fda40f6c4bb2a1a54b047ed42d89_tms', 'Club Brugge KV', 'Pro League', NULL, 'a5d6fda40f6c4bb2a1a54b047ed42d89_tms_logo.png', NULL, '/images/team/logo/a5d6fda40f6c4bb2a1a54b047ed42d89_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:17:36', '2026-06-17 06:53:29'),
(93, 'soccer', '5f374ac416594690af75d80225e9b766_trn', '7e011deebd134a70982b576df87ee5ee_tms', 'AS Monaco', 'Ligue 1', NULL, '7e011deebd134a70982b576df87ee5ee_tms_logo.png', NULL, '/images/team/logo/7e011deebd134a70982b576df87ee5ee_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:17:56', '2026-06-17 06:53:29'),
(94, 'soccer', '8663a21ea6914f029cf59cbc257aba75_trn', '822dc1845ce04cdf8227b1e7509867a4_tms', 'FC Schalke 04', 'Bundesliga 2', NULL, '822dc1845ce04cdf8227b1e7509867a4_tms_logo.png', NULL, '/images/team/logo/822dc1845ce04cdf8227b1e7509867a4_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:20:58', '2026-06-17 06:53:29'),
(95, 'soccer', '8663a21ea6914f029cf59cbc257aba75_trn', '5fe9a4b0c4e3456da1e39a8ac3f0cf27_tms', 'Hertha BSC Berlin', 'Bundesliga 2', NULL, '5fe9a4b0c4e3456da1e39a8ac3f0cf27_tms_logo.png', NULL, '/images/team/logo/5fe9a4b0c4e3456da1e39a8ac3f0cf27_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:21:10', '2026-06-17 06:53:29'),
(97, 'soccer', '64923b0d1e6a4dfc8fbb98f02a18349d_trn', 'd4495bb275974074b944dc48cc43e113_tms', 'Athletic Bilbao', 'Champions League', NULL, 'd4495bb275974074b944dc48cc43e113_tms_logo.png', NULL, '/images/team/logo/d4495bb275974074b944dc48cc43e113_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:30:34', '2026-06-17 06:53:29'),
(98, 'soccer', '64923b0d1e6a4dfc8fbb98f02a18349d_trn', '1712642370054be48030bdac139fed10_tms', 'Sporting CP', 'Champions League', NULL, '1712642370054be48030bdac139fed10_tms_logo.png', NULL, '/images/team/logo/1712642370054be48030bdac139fed10_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:31:20', '2026-06-17 06:53:29'),
(99, 'soccer', '64923b0d1e6a4dfc8fbb98f02a18349d_trn', '246f374efc9f4de4bfcaad4e4d04dd26_tms', 'Atlético Madrid', 'Champions League', NULL, '246f374efc9f4de4bfcaad4e4d04dd26_tms_logo.png', NULL, '/images/team/logo/246f374efc9f4de4bfcaad4e4d04dd26_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:31:47', '2026-06-17 06:53:29'),
(100, 'soccer', '64923b0d1e6a4dfc8fbb98f02a18349d_trn', 'a2d988e4ddb74c3ca523c9981b04931b_tms', 'Juventus FC', 'Champions League', NULL, 'a2d988e4ddb74c3ca523c9981b04931b_tms_logo.png', NULL, '/images/team/logo/a2d988e4ddb74c3ca523c9981b04931b_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:32:18', '2026-06-17 06:53:29'),
(101, 'soccer', 'ea862b4811dc4c9ca9df8797c4fc610c_trn', '66038f7407444e64b3ce32a1499c0295_tms', 'AS Roma', 'Europa League', NULL, '66038f7407444e64b3ce32a1499c0295_tms_logo.png', NULL, '/images/team/logo/66038f7407444e64b3ce32a1499c0295_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:33:04', '2026-06-17 06:53:29'),
(102, 'soccer', 'ea862b4811dc4c9ca9df8797c4fc610c_trn', 'f97fd626f4f14900a5cd38441b4e1569_tms', 'Celtic', 'Europa League', NULL, 'f97fd626f4f14900a5cd38441b4e1569_tms_logo.png', NULL, '/images/team/logo/f97fd626f4f14900a5cd38441b4e1569_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:33:22', '2026-06-17 06:53:29'),
(103, 'soccer', 'ea862b4811dc4c9ca9df8797c4fc610c_trn', '22f6ccb4332d4b29b3f93ac7d674faf4_tms', 'Bologna', 'Europa League', NULL, '22f6ccb4332d4b29b3f93ac7d674faf4_tms_logo.png', NULL, '/images/team/logo/22f6ccb4332d4b29b3f93ac7d674faf4_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:33:48', '2026-06-17 06:53:29'),
(104, 'soccer', 'ea862b4811dc4c9ca9df8797c4fc610c_trn', '66585ef9ec9049cca0dbf5676a58c572_tms', 'Nottingham Forest', 'Europa League', NULL, '66585ef9ec9049cca0dbf5676a58c572_tms_logo.png', NULL, '/images/team/logo/66585ef9ec9049cca0dbf5676a58c572_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:34:07', '2026-06-17 06:53:29'),
(105, 'soccer', 'ea862b4811dc4c9ca9df8797c4fc610c_trn', '8866a6efbf39477082cc5dc01b94b76e_tms', 'Real Betis', 'Europa League', NULL, '8866a6efbf39477082cc5dc01b94b76e_tms_logo.png', NULL, '/images/team/logo/8866a6efbf39477082cc5dc01b94b76e_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:34:26', '2026-06-17 06:53:29'),
(106, 'soccer', 'ea862b4811dc4c9ca9df8797c4fc610c_trn', '75ffe5d34dbb4a7291dec0e98b262423_tms', 'Aston Villa', 'Europa League', NULL, '75ffe5d34dbb4a7291dec0e98b262423_tms_logo.png', NULL, '/images/team/logo/75ffe5d34dbb4a7291dec0e98b262423_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-11 16:34:40', '2026-06-17 06:53:29'),
(107, 'soccer', '440ca574861446cc97b9556ab9d00f49_trn', '9c6c5ff96323471e9899c68c58957360_tms', 'Southampton FC', 'Championship', NULL, '9c6c5ff96323471e9899c68c58957360_tms_logo.png', NULL, '/images/team/logo/9c6c5ff96323471e9899c68c58957360_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:16:58', '2026-06-17 06:53:29'),
(108, 'soccer', '440ca574861446cc97b9556ab9d00f49_trn', '4525ab38a9e241d7b6d46aaf94056ba6_tms', 'Swansea City', 'Championship', NULL, '4525ab38a9e241d7b6d46aaf94056ba6_tms_logo.png', NULL, '/images/team/logo/4525ab38a9e241d7b6d46aaf94056ba6_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:22:40', '2026-06-17 06:53:29'),
(109, 'soccer', '440ca574861446cc97b9556ab9d00f49_trn', 'f312a0c71d994a0db353a438294ff0e8_tms', 'Charlton Athletic', 'Championship', NULL, 'f312a0c71d994a0db353a438294ff0e8_tms_logo.png', NULL, '/images/team/logo/f312a0c71d994a0db353a438294ff0e8_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:30:16', '2026-06-17 06:53:29'),
(110, 'soccer', '440ca574861446cc97b9556ab9d00f49_trn', 'e9e44d5917d2458bb7c6715216b19dfd_tms', 'Queens Park Rangers', 'Championship', NULL, 'e9e44d5917d2458bb7c6715216b19dfd_tms_logo.png', NULL, '/images/team/logo/e9e44d5917d2458bb7c6715216b19dfd_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:31:33', '2026-06-17 06:53:29'),
(111, 'soccer', '440ca574861446cc97b9556ab9d00f49_trn', 'fe329fcfca2243d78241b166f516d8bf_tms', 'Watford FC', 'Championship', NULL, 'fe329fcfca2243d78241b166f516d8bf_tms_logo.png', NULL, '/images/team/logo/fe329fcfca2243d78241b166f516d8bf_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:32:39', '2026-06-17 06:53:29'),
(112, 'soccer', '440ca574861446cc97b9556ab9d00f49_trn', '23f9b8fead0d47d4bcdc57b19e3b8e36_tms', 'Millwall', 'Championship', NULL, '23f9b8fead0d47d4bcdc57b19e3b8e36_tms_logo.png', NULL, '/images/team/logo/23f9b8fead0d47d4bcdc57b19e3b8e36_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:33:21', '2026-06-17 06:53:29'),
(113, 'soccer', '440ca574861446cc97b9556ab9d00f49_trn', '7fbe9b4aba3942868f5d66b3e0102733_tms', 'Leicester City', 'Championship', NULL, '7fbe9b4aba3942868f5d66b3e0102733_tms_logo.png', NULL, '/images/team/logo/7fbe9b4aba3942868f5d66b3e0102733_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:34:16', '2026-06-17 06:53:29'),
(114, 'soccer', '440ca574861446cc97b9556ab9d00f49_trn', '58b92365505f448899b531eb2cd06991_tms', 'Oxford United', 'Championship', NULL, '58b92365505f448899b531eb2cd06991_tms_logo.png', NULL, '/images/team/logo/58b92365505f448899b531eb2cd06991_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:35:34', '2026-06-17 06:53:29'),
(115, 'soccer', 'f33f946d203446b693496546a19a9300_trn', '80932b14e5d34fc3badff3c0834381b5_tms', 'Leganés', 'Segunda División', NULL, '80932b14e5d34fc3badff3c0834381b5_tms_logo.png', NULL, '/images/team/logo/80932b14e5d34fc3badff3c0834381b5_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:47:47', '2026-06-17 06:53:29'),
(116, 'soccer', 'f33f946d203446b693496546a19a9300_trn', 'c9093807ff174fde8888735c07f9d310_tms', 'Malaga', 'Segunda División', NULL, 'c9093807ff174fde8888735c07f9d310_tms_logo.png', NULL, '/images/team/logo/c9093807ff174fde8888735c07f9d310_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:48:28', '2026-06-17 06:53:29'),
(117, 'soccer', 'f33f946d203446b693496546a19a9300_trn', '125598e9a2cc4e13a571b622c50dd817_tms', 'Almeria', 'Segunda División', NULL, '125598e9a2cc4e13a571b622c50dd817_tms_logo.png', NULL, '/images/team/logo/125598e9a2cc4e13a571b622c50dd817_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:48:59', '2026-06-17 06:53:29'),
(118, 'soccer', 'f33f946d203446b693496546a19a9300_trn', '7c4ac99823414dd8b81976e93f48b22b_tms', 'Burgos', 'Segunda División', NULL, '7c4ac99823414dd8b81976e93f48b22b_tms_logo.png', NULL, '/images/team/logo/7c4ac99823414dd8b81976e93f48b22b_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:49:54', '2026-06-17 06:53:29'),
(119, 'soccer', 'f33f946d203446b693496546a19a9300_trn', 'd036fb69a42649c28f94c3356391b876_tms', 'Las Palmas', 'Segunda División', NULL, 'd036fb69a42649c28f94c3356391b876_tms_logo.png', NULL, '/images/team/logo/d036fb69a42649c28f94c3356391b876_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:50:49', '2026-06-17 06:53:29'),
(120, 'soccer', 'f33f946d203446b693496546a19a9300_trn', 'f7bd005480c44f0083460124fdbac447_tms', 'Eibar', 'Segunda División', NULL, 'f7bd005480c44f0083460124fdbac447_tms_logo.png', NULL, '/images/team/logo/f7bd005480c44f0083460124fdbac447_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:51:19', '2026-06-17 06:53:29'),
(121, 'soccer', 'f33f946d203446b693496546a19a9300_trn', 'a87942a7f35545d59d84f24ffc1d7aba_tms', 'Albacete', 'Segunda División', NULL, 'a87942a7f35545d59d84f24ffc1d7aba_tms_logo.png', NULL, '/images/team/logo/a87942a7f35545d59d84f24ffc1d7aba_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:53:48', '2026-06-17 06:53:29'),
(122, 'soccer', 'f33f946d203446b693496546a19a9300_trn', 'cd5bca8142364c6f8fbc9a7a98163f3d_tms', 'Cordoba', 'Segunda División', NULL, 'cd5bca8142364c6f8fbc9a7a98163f3d_tms_logo.png', NULL, '/images/team/logo/cd5bca8142364c6f8fbc9a7a98163f3d_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:54:15', '2026-06-17 06:53:29'),
(123, 'soccer', 'f33f946d203446b693496546a19a9300_trn', '3581dfe2e1fb44c2875ffa8ef46bf7c5_tms', 'Sporting Gijon', 'Segunda División', NULL, '3581dfe2e1fb44c2875ffa8ef46bf7c5_tms_logo.png', NULL, '/images/team/logo/3581dfe2e1fb44c2875ffa8ef46bf7c5_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 16:55:04', '2026-06-17 06:53:29'),
(133, 'soccer', '39933bfa7f4544eda06c99fc5d7d6cc3_trn', '4dda44363da64555899c802eac774b7c_tms', 'Tenerife', 'Primera Federación', NULL, '4dda44363da64555899c802eac774b7c_tms_logo.png', NULL, '/images/team/logo/4dda44363da64555899c802eac774b7c_tms_logo.png', NULL, 'active', 0, 3, 3, '2025-12-13 17:21:58', '2026-06-17 06:53:29'),
(134, 'soccer', 'f306f395644a42e09821253d13637d70_trn', 'f2190243edc34e4f969a0d1c46891a4d_tms', 'Wolverhampton Wanderers', 'Premier League', NULL, 'f2190243edc34e4f969a0d1c46891a4d_tms_logo.png', NULL, '/images/team/logo/f2190243edc34e4f969a0d1c46891a4d_tms_logo.png', NULL, 'active', 1, 3, 3, '2025-12-18 10:52:13', '2026-06-17 06:53:29'),
(135, 'soccer', '5f374ac416594690af75d80225e9b766_trn', '3fe3461d3e8a45b1b37b960f8ae25fc2_tms', 'Le Havre', 'Ligue 1', NULL, '3fe3461d3e8a45b1b37b960f8ae25fc2_tms_logo.png', NULL, '/images/team/logo/3fe3461d3e8a45b1b37b960f8ae25fc2_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-06-18 07:46:47', '2026-06-18 07:46:47'),
(136, 'soccer', 'd4af2a426fbd4fc693f770f416fb3097_trn', '9dda15a068834adf89357b43c5820cda_tms', 'Sassuolo', 'Serie A', NULL, '9dda15a068834adf89357b43c5820cda_tms_logo.png', NULL, '/images/team/logo/9dda15a068834adf89357b43c5820cda_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-06-22 05:44:31', '2026-06-22 05:44:31'),
(137, 'soccer', 'f341ae42f90a4e27a0e3f4e52015fb64_trn', '5f8ff9d7453c4d49b6103e42610550c3_tms', 'Ipswich', 'Premier League', NULL, '5f8ff9d7453c4d49b6103e42610550c3_tms_logo.png', NULL, '/images/team/logo/5f8ff9d7453c4d49b6103e42610550c3_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-06-22 09:07:34', '2026-06-22 09:11:54'),
(139, 'soccer', '19cb790e999242d08020efafb8d41c83_trn', '1fee979bec044307ab41d09ffb2b8816_tms', 'Borussia Dortmund', 'Bundesliga', NULL, '1fee979bec044307ab41d09ffb2b8816_tms_logo.png', NULL, '/images/team/logo/1fee979bec044307ab41d09ffb2b8816_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-09-28 08:40:25', '2026-09-28 08:40:25'),
(140, 'soccer', '19cb790e999242d08020efafb8d41c83_trn', '0fee74a4be3647ffac93b6d4bd81c44f_tms', 'Bayer Leverkusen', 'Bundesliga', NULL, '0fee74a4be3647ffac93b6d4bd81c44f_tms_logo.png', NULL, '/images/team/logo/0fee74a4be3647ffac93b6d4bd81c44f_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-09-28 08:40:48', '2026-09-28 08:40:48'),
(141, 'soccer', '19cb790e999242d08020efafb8d41c83_trn', 'kkk96f16091d4ad193bb322902740209_tms', 'VfB Stuttgart', 'Bundesliga', NULL, 'kkk96f16091d4ad193bb322902740209_tms_logo.png', NULL, '/images/team/logo/kkk96f16091d4ad193bb322902740209_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-09-28 08:41:18', '2026-09-28 08:41:18'),
(142, 'soccer', 'd4af2a426fbd4fc693f770f416fb3097_trn', '749f753436644b7bbae213b16d35e7ab_tms', 'Udinese', 'Serie A', NULL, '749f753436644b7bbae213b16d35e7ab_tms_logo.png', NULL, '/images/team/logo/749f753436644b7bbae213b16d35e7ab_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-09-28 08:41:53', '2026-09-28 08:41:53'),
(143, 'soccer', '80b73deff2234669a5bbebca3e9dcf15_trn', 'd54cc606e38046a1a4566421332e23c1_tms', 'Deportivo La Coruna', 'La Liga', NULL, 'd54cc606e38046a1a4566421332e23c1_tms_logo.png', NULL, '/images/team/logo/d54cc606e38046a1a4566421332e23c1_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-09-28 08:42:54', '2026-09-28 08:42:54'),
(144, 'soccer', '9e583864bdfd4b24a605ab0b083d0a07_trn', '3f3bf32a8f4248a09cb34c2963ecd81f_tms', 'Lille OSC', 'Ligue 1', NULL, '3f3bf32a8f4248a09cb34c2963ecd81f_tms_logo.png', NULL, '/images/team/logo/3f3bf32a8f4248a09cb34c2963ecd81f_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-09-28 08:43:27', '2026-09-28 08:43:27'),
(145, 'soccer', '9e583864bdfd4b24a605ab0b083d0a07_trn', '9e7bfcd0d4914969a499142194137a75_tms', 'Lens', 'Ligue 1', NULL, '9e7bfcd0d4914969a499142194137a75_tms_logo.png', NULL, '/images/team/logo/9e7bfcd0d4914969a499142194137a75_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-09-28 08:43:49', '2026-09-28 08:43:49'),
(146, 'soccer', '9e583864bdfd4b24a605ab0b083d0a07_trn', '3f25abe1b7a34381bdf3912204c057a4_tms', 'Stade Rennais FC', 'Ligue 1', NULL, '3f25abe1b7a34381bdf3912204c057a4_tms_logo.png', NULL, '/images/team/logo/3f25abe1b7a34381bdf3912204c057a4_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-09-28 08:44:18', '2026-09-28 08:44:18'),
(147, 'soccer', 'f341ae42f90a4e27a0e3f4e52015fb64_trn', 'dc5dda52153c4aff89156d49192864d0_tms', 'Coventry', 'Premier League', NULL, 'dc5dda52153c4aff89156d49192864d0_tms_logo.png', NULL, '/images/team/logo/dc5dda52153c4aff89156d49192864d0_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-09-28 08:44:55', '2026-09-28 08:44:55'),
(148, 'soccer', '19cb790e999242d08020efafb8d41c83_trn', 'c13095873fc34130bcd00d45dab0f16c_tms', 'RB Leipzig', 'Bundesliga', NULL, 'c13095873fc34130bcd00d45dab0f16c_tms_logo.png', NULL, '/images/team/logo/c13095873fc34130bcd00d45dab0f16c_tms_logo.png', NULL, 'active', 0, 3, 3, '2026-09-28 08:58:54', '2026-09-28 08:58:54');

-- --------------------------------------------------------

--
-- Table structure for table `ticket_hospitalities`
--

CREATE TABLE `ticket_hospitalities` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `event_id` varchar(100) NOT NULL COMMENT 'XS2Event event ID',
  `ticket_id` varchar(100) NOT NULL COMMENT 'XS2Event ticket ID',
  `hospitality_id` bigint(20) UNSIGNED NOT NULL COMMENT 'Reference to hospitality service',
  `custom_price_usd` decimal(10,2) DEFAULT NULL COMMENT 'Optional custom price override for this ticket',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin user who created the assignment',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Ticket to hospitality service mappings';

-- --------------------------------------------------------

--
-- Table structure for table `ticket_markups`
--

CREATE TABLE `ticket_markups` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `event_id` varchar(100) NOT NULL COMMENT 'XS2Event event ID',
  `ticket_id` varchar(100) NOT NULL COMMENT 'XS2Event ticket ID',
  `markup_price_usd` decimal(10,2) NOT NULL COMMENT 'Calculated markup amount in USD (either fixed or calculated from percentage)',
  `markup_type` enum('fixed','percentage') NOT NULL DEFAULT 'fixed' COMMENT 'Type of markup: fixed (USD amount) or percentage (% of base price)',
  `markup_percentage` decimal(5,2) DEFAULT NULL COMMENT 'Markup percentage (0-100%) when markup_type is percentage',
  `base_price_usd` decimal(10,2) NOT NULL COMMENT 'Original ticket price in USD (for reference)',
  `final_price_usd` decimal(10,2) NOT NULL COMMENT 'Base + Markup in USD',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin user who created markup',
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Admin user who last updated markup',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Event ticket markup pricing management';

-- --------------------------------------------------------

--
-- Table structure for table `why_rondo_sports`
--

CREATE TABLE `why_rondo_sports` (
  `id` int(11) NOT NULL,
  `title` varchar(255) NOT NULL,
  `description` text NOT NULL,
  `icon_url` varchar(255) NOT NULL,
  `position_order` int(11) DEFAULT 0,
  `status` enum('active','inactive') DEFAULT 'active',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `why_rondo_sports`
--

INSERT INTO `why_rondo_sports` (`id`, `title`, `description`, `icon_url`, `position_order`, `status`, `created_at`, `updated_at`, `created_by`, `updated_by`) VALUES
(1, 'Authentic & Official Tickets', 'All tickets supplied are official and guaranteed to be authentic and valid.', 'https://api.rondosportstickets.com/images/why-rondo/why-rondo-1-1776775444.jpg', 1, 'active', '2026-03-10 07:40:16', '2026-04-21 12:44:04', NULL, 3),
(2, 'Bespoke Customer Service', 'Whatever the event and whatever the ticket requirement, we are confident we can help create an occasion specifically tailored to you.', 'https://api.rondosportstickets.com/images/why-rondo/why-rondo-2-1779812768.jpg', 2, 'active', '2026-03-10 07:40:16', '2026-05-26 16:26:08', NULL, 3),
(3, 'Real Time Availability', 'Ticket availability is shown real time on our website enabling you to secure your place at events instantaneously.', 'https://api.rondosportstickets.com/images/why-rondo/why-rondo-3-1776775217.png', 3, 'active', '2026-03-10 07:40:16', '2026-04-21 12:40:17', NULL, 3);

--
-- Indexes for dumped tables
--

--
-- Indexes for table `admin_activity_logs`
--
ALTER TABLE `admin_activity_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_admin_user` (`admin_user_id`),
  ADD KEY `idx_action` (`action`),
  ADD KEY `idx_entity` (`entity_type`,`entity_id`),
  ADD KEY `idx_created_at` (`created_at`),
  ADD KEY `idx_severity` (`severity`),
  ADD KEY `idx_admin_action_date` (`admin_user_id`,`action`,`created_at`);

--
-- Indexes for table `admin_users`
--
ALTER TABLE `admin_users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_email` (`email`),
  ADD KEY `idx_email` (`email`),
  ADD KEY `idx_role_status` (`role`,`status`),
  ADD KEY `idx_last_login` (`last_login_at`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `fk_admin_created_by` (`created_by`),
  ADD KEY `idx_role_id` (`role_id`);

--
-- Indexes for table `banners`
--
ALTER TABLE `banners`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_status_order` (`status`,`position_order`),
  ADD KEY `idx_location_status` (`location`,`status`),
  ADD KEY `fk_banner_created_by` (`created_by`),
  ADD KEY `idx_event_date` (`event_date`);

--
-- Indexes for table `blogs`
--
ALTER TABLE `blogs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_blog_slug` (`slug`),
  ADD KEY `idx_blog_status_publish_date` (`status`,`publish_date`),
  ADD KEY `idx_blog_category_id` (`category_id`);

--
-- Indexes for table `blog_categories`
--
ALTER TABLE `blog_categories`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_blog_category_slug` (`slug`);

--
-- Indexes for table `blog_tags`
--
ALTER TABLE `blog_tags`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_blog_tag_slug` (`slug`);

--
-- Indexes for table `blog_tag_map`
--
ALTER TABLE `blog_tag_map`
  ADD PRIMARY KEY (`blog_id`,`tag_id`),
  ADD KEY `fk_btm_tag` (`tag_id`);

--
-- Indexes for table `bookings`
--
ALTER TABLE `bookings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_booking_reference` (`booking_reference`),
  ADD UNIQUE KEY `uq_bookings_booking_reference` (`booking_reference`),
  ADD UNIQUE KEY `unique_api_booking_id` (`api_booking_id`),
  ADD UNIQUE KEY `uq_bookings_order_key` (`order_key`),
  ADD KEY `idx_customer` (`customer_user_id`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_payment_status` (`payment_status`),
  ADD KEY `idx_event_date` (`event_date`),
  ADD KEY `idx_booking_date` (`booking_date`),
  ADD KEY `idx_venue` (`venue_name`),
  ADD KEY `idx_sport_type` (`sport_type`),
  ADD KEY `idx_total_amount` (`total_amount`),
  ADD KEY `idx_customer_status` (`customer_user_id`,`status`),
  ADD KEY `idx_event_customer` (`event_id`,`customer_user_id`),
  ADD KEY `fk_booking_modified_by` (`modified_by`),
  ADD KEY `idx_bookings_stripe_session` (`stripe_session_id`),
  ADD KEY `idx_bookings_payment_intent` (`payment_intent_id`),
  ADD KEY `idx_bookings_xs2event_status` (`xs2event_booking_status`),
  ADD KEY `idx_bookings_xs2event_synced` (`xs2event_synced_at`),
  ADD KEY `idx_bookings_eticket_status` (`eticket_status`),
  ADD KEY `idx_bookings_eticket_available` (`eticket_available_date`),
  ADD KEY `idx_bookings_download_count` (`download_count`),
  ADD KEY `idx_bookings_stripe_payment_method` (`stripe_payment_method_id`),
  ADD KEY `idx_bookings_stripe_customer` (`stripe_customer_id`),
  ADD KEY `idx_bookings_stripe_charge` (`stripe_charge_id`),
  ADD KEY `idx_bookings_payment_completed` (`payment_completed_at`),
  ADD KEY `idx_bookings_refund_id` (`refund_id`),
  ADD KEY `idx_cancellation_status` (`cancellation_status`),
  ADD KEY `idx_status_cancellation` (`status`,`cancellation_status`),
  ADD KEY `idx_bookings_api_booking_id` (`api_booking_id`),
  ADD KEY `idx_bookings_api_reservation_id` (`api_reservation_id`);
ALTER TABLE `bookings` ADD FULLTEXT KEY `ft_event_venue` (`event_name`,`venue_name`);

--
-- Indexes for table `booking_attempts`
--
ALTER TABLE `booking_attempts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_booking_operation` (`booking_id`,`operation`,`started_at`),
  ADD KEY `idx_correlation` (`correlation_id`);

--
-- Indexes for table `booking_cancellation_requests`
--
ALTER TABLE `booking_cancellation_requests`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_booking_id` (`booking_id`) COMMENT 'Fast lookup by booking',
  ADD KEY `idx_customer_user_id` (`customer_user_id`) COMMENT 'Fast lookup by customer',
  ADD KEY `idx_status` (`status`) COMMENT 'Fast filtering by status',
  ADD KEY `idx_request_date` (`request_date`) COMMENT 'Fast sorting/filtering by date',
  ADD KEY `idx_admin_user_id` (`admin_user_id`) COMMENT 'Fast lookup by admin',
  ADD KEY `idx_refund_status` (`refund_status`) COMMENT 'Fast filtering by refund status',
  ADD KEY `idx_created_at` (`created_at`) COMMENT 'Fast sorting by creation date',
  ADD KEY `idx_booking_status` (`booking_id`,`status`) COMMENT 'Fast lookup of booking cancellation status',
  ADD KEY `idx_status_request_date` (`status`,`request_date`) COMMENT 'Fast filtering and sorting';

--
-- Indexes for table `booking_creation_attempts`
--
ALTER TABLE `booking_creation_attempts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_creation_rate` (`ip_hash`,`created_at`);

--
-- Indexes for table `booking_hospitalities`
--
ALTER TABLE `booking_hospitalities`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_booking_id` (`booking_id`),
  ADD KEY `idx_hospitality_id` (`hospitality_id`),
  ADD KEY `idx_ticket_id` (`ticket_id`);

--
-- Indexes for table `booking_jobs`
--
ALTER TABLE `booking_jobs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_booking_job_dedupe` (`dedupe_key`),
  ADD KEY `idx_due_jobs` (`status`,`due_at`),
  ADD KEY `idx_job_lease` (`status`,`lease_expires_at`);

--
-- Indexes for table `booking_status_history`
--
ALTER TABLE `booking_status_history`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_booking_history` (`booking_id`,`created_at`);

--
-- Indexes for table `booking_worker_heartbeat`
--
ALTER TABLE `booking_worker_heartbeat`
  ADD PRIMARY KEY (`worker_name`);

--
-- Indexes for table `cms_pages`
--
ALTER TABLE `cms_pages`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_page_key` (`page_key`),
  ADD UNIQUE KEY `unique_slug` (`slug`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_published_at` (`published_at`),
  ADD KEY `fk_cms_last_edited_by` (`last_edited_by`);
ALTER TABLE `cms_pages` ADD FULLTEXT KEY `ft_content_search` (`title`,`content`,`meta_description`);

--
-- Indexes for table `contact_page_settings`
--
ALTER TABLE `contact_page_settings`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `countries`
--
ALTER TABLE `countries`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `country_code` (`country_code`);

--
-- Indexes for table `currencies`
--
ALTER TABLE `currencies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `code` (`code`),
  ADD KEY `idx_is_active` (`is_active`),
  ADD KEY `idx_is_default` (`is_default`),
  ADD KEY `idx_sort_order` (`sort_order`),
  ADD KEY `idx_code` (`code`);

--
-- Indexes for table `customer_activity_logs`
--
ALTER TABLE `customer_activity_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_customer_id` (`customer_id`),
  ADD KEY `idx_admin_user_id` (`admin_user_id`),
  ADD KEY `idx_action` (`action`),
  ADD KEY `idx_created_at` (`created_at`);

--
-- Indexes for table `customer_sessions`
--
ALTER TABLE `customer_sessions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_customer_id` (`customer_id`),
  ADD KEY `idx_expires_at` (`expires_at`),
  ADD KEY `idx_token_hash` (`token_hash`);

--
-- Indexes for table `customer_users`
--
ALTER TABLE `customer_users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_email` (`email`),
  ADD UNIQUE KEY `customer_id` (`customer_id`),
  ADD UNIQUE KEY `unique_customer_id` (`customer_id`),
  ADD KEY `idx_email` (`email`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_total_spent` (`total_spent`),
  ADD KEY `idx_last_booking` (`last_booking_at`),
  ADD KEY `idx_total_bookings` (`total_bookings`),
  ADD KEY `fk_customer_blocked_by` (`blocked_by`),
  ADD KEY `idx_customer_id` (`customer_id`),
  ADD KEY `idx_email_verified` (`email_verified`),
  ADD KEY `idx_last_login` (`last_login`),
  ADD KEY `idx_failed_login_attempts` (`failed_login_attempts`),
  ADD KEY `idx_city` (`city`),
  ADD KEY `idx_date_of_birth` (`date_of_birth`),
  ADD KEY `idx_gender` (`gender`);
ALTER TABLE `customer_users` ADD FULLTEXT KEY `ft_name_email` (`email`);

--
-- Indexes for table `email_logs`
--
ALTER TABLE `email_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_recipient` (`recipient_email`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_sent_at` (`sent_at`),
  ADD KEY `idx_template` (`template_name`);

--
-- Indexes for table `email_templates`
--
ALTER TABLE `email_templates`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `event_key` (`event_key`);

--
-- Indexes for table `hospitalities`
--
ALTER TABLE `hospitalities`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_is_active` (`is_active`),
  ADD KEY `idx_sort_order` (`sort_order`),
  ADD KEY `idx_created_by` (`created_by`),
  ADD KEY `idx_updated_by` (`updated_by`);

--
-- Indexes for table `hospitality_assignments`
--
ALTER TABLE `hospitality_assignments`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_hospitality_scope` (`hospitality_id`,`sport_type`,`tournament_id`,`team_id`,`category_id`,`event_id`,`ticket_id`,`venue_id`),
  ADD KEY `idx_hospitality_id` (`hospitality_id`),
  ADD KEY `idx_ha_sport_type` (`sport_type`),
  ADD KEY `idx_ha_tournament_id` (`tournament_id`),
  ADD KEY `idx_ha_team_id` (`team_id`),
  ADD KEY `idx_ha_event_id` (`event_id`),
  ADD KEY `idx_ha_ticket_id` (`ticket_id`),
  ADD KEY `idx_ha_level` (`level`),
  ADD KEY `idx_ha_is_active` (`is_active`),
  ADD KEY `idx_ha_created_by` (`created_by`),
  ADD KEY `idx_ha_updated_by` (`updated_by`),
  ADD KEY `idx_ha_category_id` (`category_id`),
  ADD KEY `idx_ha_venue_id` (`venue_id`);

--
-- Indexes for table `markup_rules`
--
ALTER TABLE `markup_rules`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_markup_scope` (`sport_type`,`tournament_id`,`team_id`,`event_id`,`ticket_id`),
  ADD KEY `idx_sport_type` (`sport_type`),
  ADD KEY `idx_tournament_id` (`tournament_id`),
  ADD KEY `idx_team_id` (`team_id`),
  ADD KEY `idx_event_id` (`event_id`),
  ADD KEY `idx_ticket_id` (`ticket_id`),
  ADD KEY `idx_level` (`level`),
  ADD KEY `idx_is_active` (`is_active`),
  ADD KEY `idx_created_by` (`created_by`),
  ADD KEY `idx_updated_by` (`updated_by`);

--
-- Indexes for table `newsletter_subscriptions`
--
ALTER TABLE `newsletter_subscriptions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_newsletter_email` (`email`);

--
-- Indexes for table `notification_outbox`
--
ALTER TABLE `notification_outbox`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_notification_dedupe` (`dedupe_key`),
  ADD KEY `idx_notification_due` (`delivery_state`,`next_attempt_at`);

--
-- Indexes for table `partners`
--
ALTER TABLE `partners`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_position_order` (`position_order`),
  ADD KEY `fk_partner_created_by` (`created_by`),
  ADD KEY `fk_partner_updated_by` (`updated_by`);

--
-- Indexes for table `permissions`
--
ALTER TABLE `permissions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `name` (`name`),
  ADD KEY `idx_name` (`name`),
  ADD KEY `idx_category` (`category`);

--
-- Indexes for table `refund_requests`
--
ALTER TABLE `refund_requests`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_refund_reference` (`refund_reference`),
  ADD KEY `idx_booking` (`booking_id`),
  ADD KEY `idx_customer` (`customer_user_id`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_priority` (`priority`),
  ADD KEY `idx_requested_at` (`requested_at`),
  ADD KEY `idx_status_priority` (`status`,`priority`),
  ADD KEY `fk_refund_reviewed_by` (`reviewed_by`),
  ADD KEY `fk_refund_processed_by` (`processed_by`);

--
-- Indexes for table `revenue_analytics`
--
ALTER TABLE `revenue_analytics`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_date_period` (`analytics_date`,`period_type`),
  ADD KEY `idx_date` (`analytics_date`),
  ADD KEY `idx_period_type` (`period_type`),
  ADD KEY `idx_total_revenue` (`total_revenue`);

--
-- Indexes for table `roles`
--
ALTER TABLE `roles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `name` (`name`),
  ADD KEY `idx_name` (`name`),
  ADD KEY `idx_level` (`level`);

--
-- Indexes for table `role_permissions`
--
ALTER TABLE `role_permissions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_role_permission` (`role_id`,`permission_id`),
  ADD KEY `idx_role_id` (`role_id`),
  ADD KEY `idx_permission_id` (`permission_id`);

--
-- Indexes for table `seo_settings`
--
ALTER TABLE `seo_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_seo_page_key` (`page_key`);

--
-- Indexes for table `stripe_webhook_events`
--
ALTER TABLE `stripe_webhook_events`
  ADD PRIMARY KEY (`event_id`);

--
-- Indexes for table `system_settings`
--
ALTER TABLE `system_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_setting_key` (`setting_key`),
  ADD KEY `idx_category` (`category`),
  ADD KEY `idx_is_public` (`is_public`),
  ADD KEY `fk_setting_updated_by` (`updated_by`);

--
-- Indexes for table `team_credentials`
--
ALTER TABLE `team_credentials`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_team` (`sport_type`,`team_id`),
  ADD KEY `idx_team_id` (`team_id`),
  ADD KEY `idx_tournament_id` (`tournament_id`),
  ADD KEY `idx_sport_type` (`sport_type`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `fk_created_by` (`created_by`),
  ADD KEY `fk_updated_by` (`updated_by`),
  ADD KEY `idx_is_featured` (`is_featured`),
  ADD KEY `idx_status_featured` (`status`,`is_featured`),
  ADD KEY `idx_sport_featured` (`sport_type`,`is_featured`);

--
-- Indexes for table `ticket_hospitalities`
--
ALTER TABLE `ticket_hospitalities`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ticket_hospitality` (`event_id`,`ticket_id`,`hospitality_id`),
  ADD KEY `idx_event_id` (`event_id`),
  ADD KEY `idx_ticket_id` (`ticket_id`),
  ADD KEY `idx_hospitality_id` (`hospitality_id`),
  ADD KEY `idx_created_by` (`created_by`),
  ADD KEY `idx_event_ticket` (`event_id`,`ticket_id`);

--
-- Indexes for table `ticket_markups`
--
ALTER TABLE `ticket_markups`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_event_ticket` (`event_id`,`ticket_id`),
  ADD KEY `idx_event_id` (`event_id`),
  ADD KEY `idx_ticket_id` (`ticket_id`),
  ADD KEY `idx_created_by` (`created_by`),
  ADD KEY `idx_updated_by` (`updated_by`),
  ADD KEY `idx_event_created` (`event_id`,`created_at`),
  ADD KEY `idx_updated_at` (`updated_at`),
  ADD KEY `idx_markup_type` (`markup_type`);

--
-- Indexes for table `why_rondo_sports`
--
ALTER TABLE `why_rondo_sports`
  ADD PRIMARY KEY (`id`),
  ADD KEY `created_by` (`created_by`),
  ADD KEY `updated_by` (`updated_by`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `admin_activity_logs`
--
ALTER TABLE `admin_activity_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `admin_users`
--
ALTER TABLE `admin_users`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `banners`
--
ALTER TABLE `banners`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- AUTO_INCREMENT for table `blogs`
--
ALTER TABLE `blogs`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- AUTO_INCREMENT for table `blog_categories`
--
ALTER TABLE `blog_categories`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `blog_tags`
--
ALTER TABLE `blog_tags`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `bookings`
--
ALTER TABLE `bookings`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=43;

--
-- AUTO_INCREMENT for table `booking_attempts`
--
ALTER TABLE `booking_attempts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `booking_cancellation_requests`
--
ALTER TABLE `booking_cancellation_requests`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Unique identifier for the cancellation request', AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT for table `booking_creation_attempts`
--
ALTER TABLE `booking_creation_attempts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=25;

--
-- AUTO_INCREMENT for table `booking_hospitalities`
--
ALTER TABLE `booking_hospitalities`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `booking_jobs`
--
ALTER TABLE `booking_jobs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `booking_status_history`
--
ALTER TABLE `booking_status_history`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `cms_pages`
--
ALTER TABLE `cms_pages`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `contact_page_settings`
--
ALTER TABLE `contact_page_settings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `countries`
--
ALTER TABLE `countries`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=244;

--
-- AUTO_INCREMENT for table `currencies`
--
ALTER TABLE `currencies`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT for table `customer_activity_logs`
--
ALTER TABLE `customer_activity_logs`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `customer_sessions`
--
ALTER TABLE `customer_sessions`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=108;

--
-- AUTO_INCREMENT for table `customer_users`
--
ALTER TABLE `customer_users`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=46;

--
-- AUTO_INCREMENT for table `email_logs`
--
ALTER TABLE `email_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `email_templates`
--
ALTER TABLE `email_templates`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=34;

--
-- AUTO_INCREMENT for table `hospitalities`
--
ALTER TABLE `hospitalities`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `hospitality_assignments`
--
ALTER TABLE `hospitality_assignments`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=58;

--
-- AUTO_INCREMENT for table `markup_rules`
--
ALTER TABLE `markup_rules`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=23;

--
-- AUTO_INCREMENT for table `newsletter_subscriptions`
--
ALTER TABLE `newsletter_subscriptions`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=36;

--
-- AUTO_INCREMENT for table `notification_outbox`
--
ALTER TABLE `notification_outbox`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `partners`
--
ALTER TABLE `partners`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=16;

--
-- AUTO_INCREMENT for table `permissions`
--
ALTER TABLE `permissions`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=34;

--
-- AUTO_INCREMENT for table `refund_requests`
--
ALTER TABLE `refund_requests`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `revenue_analytics`
--
ALTER TABLE `revenue_analytics`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=31;

--
-- AUTO_INCREMENT for table `roles`
--
ALTER TABLE `roles`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=14;

--
-- AUTO_INCREMENT for table `role_permissions`
--
ALTER TABLE `role_permissions`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=166;

--
-- AUTO_INCREMENT for table `seo_settings`
--
ALTER TABLE `seo_settings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- AUTO_INCREMENT for table `system_settings`
--
ALTER TABLE `system_settings`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=92;

--
-- AUTO_INCREMENT for table `team_credentials`
--
ALTER TABLE `team_credentials`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=155;

--
-- AUTO_INCREMENT for table `ticket_hospitalities`
--
ALTER TABLE `ticket_hospitalities`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=48;

--
-- AUTO_INCREMENT for table `ticket_markups`
--
ALTER TABLE `ticket_markups`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=41;

--
-- AUTO_INCREMENT for table `why_rondo_sports`
--
ALTER TABLE `why_rondo_sports`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `admin_activity_logs`
--
ALTER TABLE `admin_activity_logs`
  ADD CONSTRAINT `fk_log_admin_user` FOREIGN KEY (`admin_user_id`) REFERENCES `admin_users` (`id`) ON UPDATE CASCADE;

--
-- Constraints for table `admin_users`
--
ALTER TABLE `admin_users`
  ADD CONSTRAINT `fk_admin_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `banners`
--
ALTER TABLE `banners`
  ADD CONSTRAINT `fk_banner_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `blogs`
--
ALTER TABLE `blogs`
  ADD CONSTRAINT `fk_blog_category` FOREIGN KEY (`category_id`) REFERENCES `blog_categories` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `blog_tag_map`
--
ALTER TABLE `blog_tag_map`
  ADD CONSTRAINT `fk_btm_blog` FOREIGN KEY (`blog_id`) REFERENCES `blogs` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_btm_tag` FOREIGN KEY (`tag_id`) REFERENCES `blog_tags` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `bookings`
--
ALTER TABLE `bookings`
  ADD CONSTRAINT `fk_booking_customer` FOREIGN KEY (`customer_user_id`) REFERENCES `customer_users` (`id`) ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_booking_modified_by` FOREIGN KEY (`modified_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `booking_cancellation_requests`
--
ALTER TABLE `booking_cancellation_requests`
  ADD CONSTRAINT `fk_cancellation_admin` FOREIGN KEY (`admin_user_id`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_cancellation_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_cancellation_customer` FOREIGN KEY (`customer_user_id`) REFERENCES `customer_users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `booking_hospitalities`
--
ALTER TABLE `booking_hospitalities`
  ADD CONSTRAINT `fk_booking_hospitality_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_booking_hospitality_hospitality` FOREIGN KEY (`hospitality_id`) REFERENCES `hospitalities` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `cms_pages`
--
ALTER TABLE `cms_pages`
  ADD CONSTRAINT `fk_cms_last_edited_by` FOREIGN KEY (`last_edited_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `customer_activity_logs`
--
ALTER TABLE `customer_activity_logs`
  ADD CONSTRAINT `customer_activity_logs_ibfk_1` FOREIGN KEY (`customer_id`) REFERENCES `customer_users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `customer_activity_logs_ibfk_2` FOREIGN KEY (`admin_user_id`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `customer_sessions`
--
ALTER TABLE `customer_sessions`
  ADD CONSTRAINT `customer_sessions_ibfk_1` FOREIGN KEY (`customer_id`) REFERENCES `customer_users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `customer_users`
--
ALTER TABLE `customer_users`
  ADD CONSTRAINT `fk_customer_blocked_by` FOREIGN KEY (`blocked_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `hospitalities`
--
ALTER TABLE `hospitalities`
  ADD CONSTRAINT `fk_hospitality_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_hospitality_updated_by` FOREIGN KEY (`updated_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `hospitality_assignments`
--
ALTER TABLE `hospitality_assignments`
  ADD CONSTRAINT `fk_ha_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_ha_hospitality` FOREIGN KEY (`hospitality_id`) REFERENCES `hospitalities` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_ha_updated_by` FOREIGN KEY (`updated_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `markup_rules`
--
ALTER TABLE `markup_rules`
  ADD CONSTRAINT `fk_markup_rule_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_markup_rule_updated_by` FOREIGN KEY (`updated_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `partners`
--
ALTER TABLE `partners`
  ADD CONSTRAINT `fk_partner_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_partner_updated_by` FOREIGN KEY (`updated_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `refund_requests`
--
ALTER TABLE `refund_requests`
  ADD CONSTRAINT `fk_refund_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_refund_customer` FOREIGN KEY (`customer_user_id`) REFERENCES `customer_users` (`id`) ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_refund_processed_by` FOREIGN KEY (`processed_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_refund_reviewed_by` FOREIGN KEY (`reviewed_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `role_permissions`
--
ALTER TABLE `role_permissions`
  ADD CONSTRAINT `role_permissions_ibfk_1` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `role_permissions_ibfk_2` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `system_settings`
--
ALTER TABLE `system_settings`
  ADD CONSTRAINT `fk_setting_updated_by` FOREIGN KEY (`updated_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `team_credentials`
--
ALTER TABLE `team_credentials`
  ADD CONSTRAINT `fk_team_cred_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_team_cred_updated_by` FOREIGN KEY (`updated_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `ticket_hospitalities`
--
ALTER TABLE `ticket_hospitalities`
  ADD CONSTRAINT `fk_ticket_hospitality_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_ticket_hospitality_hospitality` FOREIGN KEY (`hospitality_id`) REFERENCES `hospitalities` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Constraints for table `ticket_markups`
--
ALTER TABLE `ticket_markups`
  ADD CONSTRAINT `fk_markup_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_markup_updated_by` FOREIGN KEY (`updated_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `why_rondo_sports`
--
ALTER TABLE `why_rondo_sports`
  ADD CONSTRAINT `why_rondo_sports_ibfk_1` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `why_rondo_sports_ibfk_2` FOREIGN KEY (`updated_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
