# 🔍 Linkt - Feature Discovery & Matching

> **Concept** : Système de découverte de personnes par affinités avec matching intelligent. Développe ton réseau, pas juste tes contacts.

---

## 📊 ANALYSE STRATÉGIQUE

### ✅ Forces du concept

#### 1. **Différenciateur MAJEUR**

- **WhatsApp/Telegram** = contacts existants uniquement (limitation)
- **Notre app** = découverte + contacts = **2 apps en 1**
- **USP clair** : "Développe ton réseau, pas juste tes contacts"

#### 2. **Timing PARFAIT**

- Networking post-COVID en forte demande
- Explosion du freelancing/entrepreneuriat
- Apps "business" (LinkedIn) trop formelles
- Apps "dating" (Tinder) inadaptées pour le professionnel

#### 3. **Cas d'usage KILLER**

| Segment                     | Besoin                                       | Potentiel                                 |
| --------------------------- | -------------------------------------------- | ----------------------------------------- |
| 🚀 Freelances/Entrepreneurs | Trouver clients, partenaires, collaborateurs | 💰 ÉNORME - Ils paient pour du networking |
| 🎓 Étudiants                | Coloc, groupes d'étude, événements           | 📈 Viralité facile, marché gigantesque    |
| 🌍 Expats/Voyageurs         | Rencontrer des locaux, faire des activités   | 🌟 Besoin réel, peu de solutions          |
| 🎨 Passionnés               | Gaming, photo, sport, musique                | 💪 Engagement fort, fidélité élevée       |

#### 4. **Monétisation CLAIRE**

```
┌─────────────────────────────────────────────┐
│  GRATUIT                │  PREMIUM (€4.99)  │
├─────────────────────────┼───────────────────┤
│  • 50 likes/jour        │  • Likes illimités│
│  • Messages illimités   │  • 5 Super Likes  │
│  • Profil basique       │  • Voir qui like  │
│                         │  • Boost profil   │
│                         │  • Stats avancées │
└─────────────────────────┴───────────────────┘
```

---

## ⚠️ DÉFIS À ANTICIPER

### 1. Masse critique

**Problème** : Il faut assez d'utilisateurs pour que ça fonctionne

**Solutions** :

- ✅ Lancer par ville (Paris → Lyon → Marseille)
- ✅ Catégories nichées au début ("Tech & Startups")
- ✅ Système d'invitations (1 user = 5 invites)
- ✅ Beta fermée avec influenceurs/entrepreneurs

### 2. Qualité des profils

**Problème** : Faux profils, spammeurs, arnaques

**Solutions** :

- ✅ Vérification email obligatoire
- ✅ Vérification LinkedIn optionnelle (badge)
- ✅ Système de réputation (notes après match)
- ✅ Modération active
- ✅ Limite stricte : 50 likes/jour gratuit

### 3. Vie privée

**Problème** : Réticence au partage d'infos

**Solutions** :

- ✅ Opt-in (désactivé par défaut)
- ✅ Contrôle total (on/off discovery)
- ✅ Localisation floue (ville + rayon, pas GPS précis)
- ✅ Masquage d'informations au choix
- ✅ Mode invisible (voir sans être vu - premium)

### 4. Modération

**Problème** : Comportements inappropriés

**Solutions** :

- ✅ Report en 1 clic
- ✅ Auto-ban après 3 reports validés
- ✅ Guidelines claires (pas de dating, pas de vente agressive)
- ✅ IA pour détecter messages louches
- ✅ Équipe de modération (phase 1 : manuelle)

---

## 🏗️ ARCHITECTURE TECHNIQUE

### Modèles de données

```dart
// 1. Profil avec intérêts
class UserInterests {
  final String userId;
  final List<String> passions;              // ['Sport', 'Tech', 'Musique']
  final List<String> professionalGoals;     // ['Vente', 'Networking', 'Recrutement']
  final List<String> lookingFor;            // ['Clients', 'Amis', 'Collaborateurs']
  final String? bio;
  final String? city;
  final String? ageRange;                   // '18-25', '25-35', etc.
  final String? industry;                   // 'Tech', 'Marketing', etc.

  // Paramètres
  final bool isOpenToMatch;                 // Opt-in/opt-out
  final int maxDistance;                    // km (si localisation)
  final DateTime lastActive;

  // Vérification
  final bool emailVerified;
  final bool linkedinVerified;
  final double reputationScore;             // 0-5 étoiles
}

// 2. Suggestion de match
class MatchSuggestion {
  final String userId;
  final UserModel user;
  final UserInterests interests;
  final double matchScore;                  // 0-100%
  final List<String> commonInterests;
  final List<String> commonGoals;
  final String matchReason;                 // "Vous partagez 5 passions communes"
  final int distance;                       // en km
  final DateTime suggestedAt;
}

// 3. Action de matching
class MatchAction {
  final String userId;
  final String targetUserId;
  final String action;                      // 'like', 'pass', 'super_like'
  final DateTime actionAt;
  final String? message;                    // Message personnalisé (super like)
}

// 4. Match
class Match {
  final String id;
  final List<String> participants;          // [userId1, userId2]
  final DateTime matchedAt;
  final String status;                      // 'active', 'expired', 'blocked'
  final String? conversationId;             // Créée après match mutuel
  final String initiatorId;                 // Qui a liké en premier
  final bool autoMessageSent;
}

// 5. Paramètres de confidentialité
class DiscoverySettings {
  final bool showInDiscovery;               // Opt-in/opt-out
  final bool showLocation;                  // Partager ou non
  final bool allowAutoMessages;             // Accepter messages auto
  final List<String> blockedCategories;     // Ne pas voir certains types
  final int dailyLikeLimit;                 // Max likes/jour (50 gratuit, ∞ premium)
  final bool invisibleMode;                 // Premium : voir sans être vu
  final String visibility;                  // 'everyone', 'verified_only', 'premium_only'
}
```

---

## 🧮 ALGORITHME DE MATCHING

### Score de compatibilité (0-100%)

```dart
double calculateMatchScore(UserInterests user1, UserInterests user2) {
  double score = 0.0;

  // 1. Passions communes (35% du score)
  final commonPassions = user1.passions
      .where((p) => user2.passions.contains(p))
      .toList();
  if (user1.passions.isNotEmpty && user2.passions.isNotEmpty) {
    score += (commonPassions.length /
              max(user1.passions.length, user2.passions.length)) * 35;
  }

  // 2. Objectifs professionnels compatibles (30%)
  final commonGoals = user1.professionalGoals
      .where((g) => user2.professionalGoals.contains(g))
      .toList();
  if (user1.professionalGoals.isNotEmpty && user2.professionalGoals.isNotEmpty) {
    score += (commonGoals.length /
              max(user1.professionalGoals.length, user2.professionalGoals.length)) * 30;
  }

  // 3. "Looking for" compatible (15%)
  // Ex: user1 cherche "Clients" et user2 cherche "Fournisseurs" = bon match
  final compatibleGoals = _checkGoalCompatibility(user1.lookingFor, user2.lookingFor);
  score += compatibleGoals * 15;

  // 4. Proximité géographique (10%)
  if (user1.city == user2.city) {
    score += 10;
  } else if (user1.city != null && user2.city != null) {
    // Bonus si même région
    final distance = _calculateDistance(user1.city, user2.city);
    if (distance < user1.maxDistance) {
      score += 5;
    }
  }

  // 5. Tranche d'âge similaire (5%)
  if (user1.ageRange == user2.ageRange) {
    score += 5;
  }

  // 6. Secteur d'activité compatible (5%)
  if (user1.industry == user2.industry) {
    score += 5;
  }

  // Bonus : Profils vérifiés (+5%)
  if (user1.linkedinVerified && user2.linkedinVerified) {
    score += 5;
  }

  // Bonus : Bonne réputation (+5%)
  if (user1.reputationScore >= 4.0 && user2.reputationScore >= 4.0) {
    score += 5;
  }

  return score.clamp(0, 100);
}

// Seuils de suggestion
// >= 70% : Excellent match (affiché en premier)
// >= 50% : Bon match
// >= 30% : Match acceptable
// < 30% : Non suggéré
```

---

## 🎨 DESIGN UX/UI

### 1. Écran de Configuration des Intérêts

```
┌─────────────────────────────────────┐
│  ← 🎯 Configure ton profil          │
├─────────────────────────────────────┤
│                                     │
│  📌 Tes passions (3 minimum)        │
│  ┌─────────────────────────────┐   │
│  │ 🎮 Gaming  🎨 Art  📚 Lecture│   │
│  │ ⚽ Sport   💻 Tech  🎵 Musique│   │
│  │ ✈️ Voyage  🍳 Cuisine         │   │
│  └─────────────────────────────┘   │
│  [+ Ajouter une passion]            │
│                                     │
│  💼 Ton activité                    │
│  [Dropdown: Tech, Marketing...]     │
│                                     │
│  🎯 Tu cherches à :                 │
│  ☑ Développer mon business          │
│  ☑ Faire du networking              │
│  ☐ Trouver des amis                 │
│  ☐ Collaborer sur des projets       │
│                                     │
│  📍 Localisation                    │
│  [Paris, France] 🌍                 │
│  Rayon max : [50 km] ━━●━━━         │
│                                     │
│  🔒 Confidentialité                 │
│  ☑ Apparaître dans la découverte    │
│  ☑ Partager ma localisation         │
│  ☐ Mode invisible (Premium)         │
│                                     │
│  [Enregistrer et découvrir] →       │
└─────────────────────────────────────┘
```

### 2. Écran de Découverte (Swipe)

```
┌─────────────────────────────────────┐
│  🔍 Découvrir   [Filtres ⚙️]        │
├─────────────────────────────────────┤
│                                     │
│       Marie Dubois, 28              │
│      📍 Paris (5 km) • En ligne     │
│      💼 Entrepreneure Tech          │
│      ✅ Profil vérifié              │
│                                     │
│   ┌─────────────────────────────┐  │
│   │                             │  │
│   │    [Photo de profil]        │  │
│   │                             │  │
│   │    ⭐ 4.8/5 (12 reviews)    │  │
│   └─────────────────────────────┘  │
│                                     │
│  💬 "Je cherche des partenaires     │
│      pour lancer ma startup"        │
│                                     │
│  ✨ 87% de compatibilité            │
│                                     │
│  🎯 Vous partagez :                 │
│  • 💻 Tech & Innovation             │
│  • 🚀 Entrepreneuriat               │
│  • ✈️ Voyage                        │
│                                     │
│  💼 Elle cherche :                  │
│  • Développeurs                     │
│  • Co-founders                      │
│  • Investisseurs                    │
│                                     │
│  [Voir plus d'infos ↓]              │
│                                     │
│   ┌─────────┐       ┌─────────┐    │
│   │    ❌    │       │    💚    │    │
│   │  PASSER │       │  LIKER  │    │
│   └─────────┘       └─────────┘    │
│        [⭐ Super Like]               │
└─────────────────────────────────────┘
```

### 3. Animation de Match

```
┌─────────────────────────────────────┐
│                                     │
│           🎉 C'EST UN MATCH ! 🎉    │
│                                     │
│    ┌─────┐           ┌─────┐       │
│    │ Toi │    ❤️     │Marie│       │
│    └─────┘           └─────┘       │
│                                     │
│   Vous pouvez maintenant discuter ! │
│                                     │
│   📨 Message automatique envoyé :   │
│   ┌─────────────────────────────┐  │
│   │ "Salut Marie ! J'ai vu      │  │
│   │  qu'on partage un intérêt   │  │
│   │  pour le Tech et l'entre-   │  │
│   │  preneuriat. J'aimerais     │  │
│   │  échanger avec toi ! 😊"    │  │
│   └─────────────────────────────┘  │
│                                     │
│   [Personnaliser le message]        │
│   [Aller à la conversation] →       │
│                                     │
└─────────────────────────────────────┘
```

### 4. Écran "Mes Matchs"

```
┌─────────────────────────────────────┐
│  💬 Mes matchs    [Filtrer ▼]       │
├─────────────────────────────────────┤
│                                     │
│  🔥 Récents (3)                     │
│  ┌─────────────────────────────┐   │
│  │ 👤 Marie • 87% • 2h          │   │
│  │ "Salut ! Oui je suis..."    │   │
│  │                        [💬]  │   │
│  └─────────────────────────────┘   │
│  ┌─────────────────────────────┐   │
│  │ 👤 Thomas • 76% • 1j         │   │
│  │ "Super, on peut se call?"   │   │
│  │                        [💬]  │   │
│  └─────────────────────────────┘   │
│                                     │
│  📅 Cette semaine (5)               │
│  [Liste...]                         │
│                                     │
│  📊 Statistiques                    │
│  • 12 matchs ce mois                │
│  • 8 conversations actives          │
│  • 4.5/5 note moyenne               │
│                                     │
└─────────────────────────────────────┘
```

---

## 🚀 PLAN D'IMPLÉMENTATION

### Phase 1 : MVP (2 semaines)

#### Semaine 1 : Backend + Data

- [x] Créer modèles (UserInterests, Match, MatchAction)
- [x] Service de matching (MatchingService)
- [x] Algorithme de score
- [x] Firestore rules pour discovery
- [x] Storage des préférences

#### Semaine 2 : UI + Flow

- [x] Écran configuration intérêts
- [x] Écran de swipe basique
- [x] Animation de match
- [x] Envoi message auto
- [x] Écran "Mes matchs"

### Phase 2 : Amélioration (2 semaines)

#### Semaine 3 : Features avancées

- [ ] Super Like (1/jour gratuit)
- [ ] Undo dernier swipe
- [ ] Filtres avancés
- [ ] Profil détaillé
- [ ] Système de réputation

#### Semaine 4 : Sécurité + Modération

- [ ] Rate limiting (50 likes/jour)
- [ ] Report système
- [ ] Modération backend
- [ ] Vérification email obligatoire
- [ ] Analytics du matching

### Phase 3 : Premium (1 semaine)

#### Semaine 5 : Monétisation

- [ ] Likes illimités
- [ ] Mode invisible
- [ ] Voir qui t'a liké
- [ ] Boost profil (30 min en avant)
- [ ] Stats avancées
- [ ] Intégration paiement (Stripe/RevenueCat)

---

## 📊 MÉTRIQUES DE SUCCÈS

### KPIs à suivre

| Métrique                 | Objectif Mois 1 | Objectif Mois 3 | Objectif Mois 6 |
| ------------------------ | --------------- | --------------- | --------------- |
| **Utilisateurs actifs**  | 100             | 1,000           | 10,000          |
| **Taux de matching**     | 20%             | 30%             | 40%             |
| **Messages post-match**  | 60%             | 70%             | 80%             |
| **Taux de rétention J7** | 30%             | 40%             | 50%             |
| **Conversion premium**   | 2%              | 5%              | 10%             |
| **NPS (satisfaction)**   | 40              | 50              | 60              |

### Indicateurs qualité

- **Taux de report** : < 1%
- **Délai de modération** : < 24h
- **Score de match moyen** : > 60%
- **Profils vérifiés** : > 80%
- **Faux profils détectés** : < 0.1%

---

## 🎯 STRATÉGIE DE LANCEMENT

### 1. Beta Fermée (Mois 1)

**Objectif** : 100 early adopters triés sur le volet

**Profil cible** :

- Entrepreneurs / Freelances Tech (Paris)
- Étudiants grandes écoles (HEC, Centrale, etc.)
- Influenceurs micro (5k-50k followers)

**Acquisition** :

- Invitations personnelles
- Posts LinkedIn/Twitter ciblés
- Événements networking (Meetups)

**Feedback** :

- Call 1-to-1 avec 20 users
- Survey après 2 semaines
- Analytics comportementales

### 2. Beta Ouverte (Mois 2-3)

**Objectif** : 1,000 utilisateurs

**Expansion** :

- Catégories : Tech, Marketing, Design
- Villes : Paris, Lyon, Bordeaux
- Système d'invitations (1 user = 5 invites)

**Marketing** :

- Content marketing (blog, LinkedIn)
- Partenariats écoles/incubateurs
- Product Hunt launch

### 3. Lancement Public (Mois 4+)

**Objectif** : 10,000+ utilisateurs

**Scale** :

- Toutes catégories
- Top 10 villes France
- Ads Facebook/Instagram
- Influencer marketing

---

## 💰 MODÈLE ÉCONOMIQUE

### Freemium

#### Gratuit (80% des users)

- 50 likes/jour
- Messages illimités
- 1 Super Like/jour
- Profil basique
- Matchs illimités

#### Premium (€4.99/mois ou €49/an)

- Likes illimités
- 5 Super Likes/jour
- Voir qui t'a liké
- Mode invisible
- Boost profil (1/mois)
- Stats avancées
- Priorité dans suggestions
- Badge "Premium"

#### Premium+ (€9.99/mois)

- Tout Premium +
- Boost illimité
- Super Likes illimités
- Accès early features
- Support prioritaire
- Analytics pro

### Projections (Mois 6)

```
10,000 utilisateurs
├─ 8,000 gratuit (80%)
├─ 1,500 Premium (15%) → €7,485/mois
└─   500 Premium+ (5%) → €4,995/mois
                         ─────────────
                         €12,480/mois
                         €149,760/an
```

---

## ⚖️ ASPECTS LÉGAUX

### RGPD & Privacy

- [x] Consentement explicite pour discovery
- [x] Droit à l'oubli (suppression données)
- [x] Export des données personnelles
- [x] Opt-out facile
- [x] Anonymisation après 90j d'inactivité
- [x] Cookies : consentement requis

### Modération

- [x] CGU claires (pas de dating, pas de harcèlement)
- [x] Âge minimum : 18 ans (vérification)
- [x] Report facile et traitement rapide
- [x] Sanctions graduées (warning → ban)
- [x] Équipe de modération (phase 1 : manuelle)

### Responsabilité

- [x] Disclaimer : plateforme d'échange, pas responsable des rencontres IRL
- [x] Guidelines de sécurité (ne pas partager infos sensibles)
- [x] Vérification d'identité encouragée

---

## 🔒 SÉCURITÉ & ANTI-FRAUDE

### Détection de faux profils

```dart
class ProfileValidator {
  Future<bool> validateProfile(UserInterests profile) async {
    int suspicionScore = 0;

    // 1. Email non vérifié
    if (!profile.emailVerified) suspicionScore += 30;

    // 2. Profil incomplet
    if (profile.passions.length < 3) suspicionScore += 20;
    if (profile.bio == null || profile.bio!.length < 50) suspicionScore += 15;

    // 3. Photo de profil
    final hasProfilePic = await _hasProfilePicture(profile.userId);
    if (!hasProfilePic) suspicionScore += 25;

    // 4. Comportement suspect
    final likeRate = await _getDailyLikeRate(profile.userId);
    if (likeRate > 100) suspicionScore += 40; // Spam

    // 5. Reports reçus
    final reports = await _getReportCount(profile.userId);
    if (reports > 0) suspicionScore += reports * 20;

    // Seuils
    if (suspicionScore >= 80) {
      await _flagForReview(profile.userId);
      return false;
    }

    return true;
  }
}
```

### Rate Limiting

```dart
// Anti-spam stricte
class MatchingRateLimiter {
  static const int FREE_DAILY_LIMIT = 50;
  static const int PREMIUM_DAILY_LIMIT = 999999;

  Future<bool> canLike(String userId) async {
    final user = await _getUser(userId);
    final todayLikes = await _getTodayLikeCount(userId);

    final limit = user.isPremium
        ? PREMIUM_DAILY_LIMIT
        : FREE_DAILY_LIMIT;

    return todayLikes < limit;
  }

  // Super Like : 1/jour gratuit, 5/jour premium
  Future<bool> canSuperLike(String userId) async {
    final user = await _getUser(userId);
    final todaySuperLikes = await _getTodaySuperLikeCount(userId);

    final limit = user.isPremium ? 5 : 1;
    return todaySuperLikes < limit;
  }
}
```

---

## 📈 ANALYTICS À TRACKER

### Comportement utilisateur

```dart
// Firebase Analytics events
void trackMatchingEvents() {
  // Discovery
  analytics.logEvent('discovery_screen_viewed');
  analytics.logEvent('profile_swiped', parameters: {
    'action': 'like|pass|super_like',
    'match_score': 87,
  });

  // Matching
  analytics.logEvent('match_created', parameters: {
    'match_score': 87,
    'time_to_match': '2 days', // Temps entre like et match mutuel
  });

  // Engagement
  analytics.logEvent('match_message_sent', parameters: {
    'auto_message': false,
    'time_after_match': '5 minutes',
  });

  // Conversion
  analytics.logEvent('premium_purchased', parameters: {
    'plan': 'monthly|yearly',
    'from_screen': 'discovery|match_list',
  });
}
```

### Dashboards à créer

1. **Discovery Funnel**

   - Profiles vus → Likes → Matchs → Messages → Conversations actives

2. **Engagement**

   - DAU/MAU
   - Temps moyen par session
   - Taux de retour J1/J7/J30

3. **Quality**

   - Score de match moyen
   - Taux de report
   - Taux de profils vérifiés

4. **Revenue**
   - MRR (Monthly Recurring Revenue)
   - Churn rate
   - LTV (Lifetime Value)

---

## 🎪 POSITIONNEMENT vs CONCURRENCE

|                           | WhatsApp | LinkedIn     | Tinder         | Bumble Bizz | **NOUS**          |
| ------------------------- | -------- | ------------ | -------------- | ----------- | ----------------- |
| **Messaging**             | ✅       | ✅           | ✅             | ✅          | ✅                |
| **Discovery**             | ❌       | 🟡 Recherche | ✅ Swipe       | ✅ Swipe    | ✅ Smart matching |
| **Professionnel**         | 🟡       | ✅           | ❌             | ✅          | ✅                |
| **Social/Amical**         | ✅       | ❌           | 🟡             | ❌          | ✅                |
| **Matching par intérêts** | ❌       | ❌           | 🟡             | 🟡          | ✅ Avancé         |
| **Gratuit & utilisable**  | ✅       | 🟡 Limité    | 🟡 Très limité | 🟡 Limité   | ✅                |
| **Groupes**               | ✅       | ❌           | ❌             | ❌          | ✅                |
| **Messages vocaux**       | ✅       | ❌           | ❌             | ❌          | ✅                |
| **UX moderne**            | 🟡       | 🟡           | ✅             | ✅          | ✅                |

**L'avantage unique de Linkt** :

> "La seule app qui combine messaging complet (texte, vocal, groupe) + discovery intelligente + networking pro + social casual"

**Tagline** : "Get Linkt. Stay Connected."

---

## 💡 IDÉES FUTURES

### Court terme (0-3 mois)

- [ ] Événements locaux suggérés
- [ ] Groupes par intérêt (ex: "Entrepreneurs Paris")
- [ ] Icebreakers (questions pour démarrer conversation)
- [ ] Badges de vérification (LinkedIn, Portfolio)

### Moyen terme (3-6 mois)

- [ ] Recommandations améliorées par IA
- [ ] Événements networking in-app (webinars, meetups)
- [ ] Système de referral (parraine un ami → bonus)
- [ ] Intégration calendrier (organiser call/rencontre)

### Long terme (6-12 mois)

- [ ] Version desktop/web
- [ ] API publique (pour événements, écoles)
- [ ] Marketplace (offres d'emploi, services)
- [ ] Expansion internationale

---

## 🎯 VERDICT FINAL

### Note : **9/10** 🌟

**Forces** :

- ✅ Différenciateur clair
- ✅ Besoin réel identifié
- ✅ Modèle économique viable
- ✅ Sticky (effet réseau)
- ✅ Plusieurs segments adressables

**Risques** :

- ⚠️ Besoin de masse critique
- ⚠️ Modération coûteuse
- ⚠️ Concurrence indirecte (LinkedIn, Bumble Bizz)

**Recommandation** :

> **GO !** Mais lance en beta fermée, avec 1 segment ultra-ciblé (ex: Entrepreneurs Tech Paris), prouve le concept, itère, puis scale.

---

## 🚦 CHECKLIST DE LANCEMENT

### Avant Beta

- [ ] Modèles de données finalisés
- [ ] Algorithme de matching testé
- [ ] UI/UX validée par 5 users
- [ ] Modération manuelle en place
- [ ] Analytics configurées
- [ ] Privacy policy + CGU rédigées
- [ ] Firestore rules sécurisées

### Beta Fermée

- [ ] 100 early adopters recrutés
- [ ] Onboarding testé (< 2 min)
- [ ] Première semaine : 30% de matching
- [ ] Feedback calls avec 20 users
- [ ] Taux de bugs critique < 1%

### Beta Ouverte

- [ ] 1,000 utilisateurs
- [ ] Taux de rétention J7 > 30%
- [ ] Premium activé
- [ ] Première conversion payante
- [ ] Product Hunt launch

### Lancement Public

- [ ] 10,000+ utilisateurs
- [ ] MRR > €5,000
- [ ] Équipe de modération (3 personnes)
- [ ] Press coverage (TechCrunch, Maddyness)
- [ ] Expansion 5 villes

---

## 📞 PROCHAINES ÉTAPES

1. **Valider le concept** : Interviews avec 20 potentiels users
2. **Prototyper** : Figma des écrans clés
3. **Développer MVP** : 2-3 semaines de dev
4. **Recruter beta testers** : 100 early adopters
5. **Lancer & itérer** : Feedback loops rapides

**Question** : On commence par implémenter le MVP ou tu veux d'abord valider avec des interviews/prototypes ?

---

**Dernière mise à jour** : 2025-01-16  
**Version** : 1.0-proposal  
**Status** : En planification
