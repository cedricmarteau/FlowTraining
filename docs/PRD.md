# PRD — Flow Training

**Version** : 0.1 (MVP)

**Plateformes** : iOS 17+, watchOS 10+

**Cible implémentation** : Cursor (Xcode project, Swift 5.9+, SwiftUI)

**Date** : Avril 2026

---

## 1. Vision produit

### 1.1 Problème

Les apps de sport existantes imposent des programmes rigides (X séances/semaine, progression linéaire, rappels culpabilisants). Résultat : l'utilisateur abandonne dès qu'il décroche du rythme. Le sport devient une contrainte, pas un plaisir.

### 1.2 Proposition de valeur

Flow Training inverse le modèle : **pas de programme, pas d'objectif hebdomadaire, pas de rappel**. L'app observe l'état physiologique et émotionnel de l'utilisateur en continu, et se contente d'être **disponible instantanément** quand la motivation surgit.

> **Principe core** : « Je veux bouger maintenant » → l'app propose en < 10 secondes une séance adaptée à l'état actuel du corps.
> 

**Format de séance standard** : hybride **course + cross training** dans la même session. C'est le format le plus efficient (cardio + muscu + mobilité en une séance) et le plus aligné avec la promesse « sport léger » — une seule app, une seule séance, tous les bienfaits. Référence UX d'inspiration : l'app Workouts d'Apple (vue Intervalles).

### 1.3 Non-objectifs (MVP)

- Pas de coaching long terme, pas de plan structuré
- Pas de social / feed / classement
- Pas de programmes thématiques (« perte de poids », « marathon »)
- Pas de vidéos d'exercices pré-enregistrées (audio + texte suffit au MVP)

### 1.4 Principes de design

1. **Zero-friction start** : entre l'envie et le début de la séance, max 2 taps
2. **Écoute du corps** : la recommandation dépend de HRV, sommeil, charge récente, humeur saisie
3. **Extensibilité opportuniste** : proposer de prolonger seulement si l'utilisateur le demande implicitement (en étant encore actif à la fin)
4. **Silence par défaut** : aucune notification push non sollicitée
5. **Natif-first** : privilégier au maximum les composants, frameworks et patterns natifs Apple (SwiftUI, HealthKit, WorkoutKit, SF Symbols, HIG). Pas de dépendances tierces au MVP. Objectif : cohérence visuelle avec l'écosystème, performances, maintenabilité, et intégration naturelle avec l'app Santé / Workout d'Apple.

---

## 2. Personas

### 2.1 Persona primaire — « Julie, 34 ans, product designer »

- Fait du sport par vagues, 0 à 4 fois par semaine selon la forme
- Déteste se sentir « en retard » sur un programme
- Possède Apple Watch, track son sommeil
- Motivation imprévisible : parfois un mardi soir, parfois un dimanche matin

### 2.2 Persona secondaire — « Marc, 42 ans, cadre »

- Pratique occasionnelle course à pied + quelques pompes
- Veut se remettre au sport sans pression
- Apprécie les séances courtes (15-25 min)

---

## 3. User flows critiques

### 3.1 Flow principal — « Envie spontanée de bouger »

```
[iPhone ou Watch]
  ↓
Utilisateur ouvre l'app (1 tap)
  ↓
Écran d'accueil affiche : "Tu te sens comment ?"
  → Barre horizontale 1-5 (énergie) + emoji humeur (3 options)
  ↓
L'app calcule en < 1s une séance adaptée :
  - Type (cross training OU course)
  - Durée cible (10 / 20 / 30 min)
  - Intensité (Z1 / Z2 / Z3)
  ↓
Écran "Séance proposée" :
  - Nom / durée / intensité
  - Bouton [Démarrer] (gros, centré)
  - Bouton secondaire [Autre séance]
  ↓
Décompte 3..2..1 → séance démarre
  ↓
Pendant la séance :
  - Watch : HR live, minuteur, prochain bloc
  - iPhone (si posé) : écran ambiant, audio guidage optionnel
  ↓
Fin de durée cible → écran "Encore motivé ?"
  - [Oui, +10 min] / [Oui, +20 min] / [Non, terminer]
  ↓
Si prolongation : nouveau bloc ajouté, boucle possible
  ↓
Terminer → résumé rapide + sauvegarde HealthKit (Workout)
```

### 3.2 Flow secondaire — « Check-in passif »

L'app ne notifie pas, mais un widget iOS + complication Watch affichent un score de « readiness » quotidien (0-100) pour que l'utilisateur voit d'un coup d'œil si son corps est prêt. **C'est à l'utilisateur d'initier, pas à l'app.**

---

## 4. Spécifications fonctionnelles

### 4.1 Modules MVP

| Module | Description | Priorité |
| --- | --- | --- |
| **Readiness Engine** | Calcule un score 0-100 à partir de HRV, sommeil, charge 7j, RPE perçu | P0 |
| **Session Recommender** | Choisit type/durée/intensité en fonction de readiness + saisie instant | P0 |
| **Workout Player (iOS)** | Lecteur de séance avec audio/visuel, timer, blocs structurés | P0 |
| **Workout Player (watchOS)** | Version native Watch avec HR, haptiques, contrôle de séance | P0 |
| **Extension Proposal** | Popup fin de séance proposant prolongation | P0 |
| **HealthKit Sync** | Lecture (sommeil, HRV, activité) + écriture (workout) | P0 |
| **Session Library** | Catalogue local de blocs d'exercices (cross training + run) | P0 |
| **History & Insights** | Vue simple des séances passées, pas de graphiques complexes | P1 |
| **Mood Journal** | Saisie rapide humeur/énergie (aussi hors séance) | P1 |

### 4.2 Readiness Engine — spec détaillée

**Entrées (via HealthKit)** :

- `HKQuantityTypeIdentifier.heartRateVariabilitySDNN` (nuit dernière)
- `HKCategoryTypeIdentifier.sleepAnalysis` (durée + qualité estimée)
- `HKQuantityTypeIdentifier.activeEnergyBurned` (7 derniers jours)
- `HKWorkoutType` (séances 7 derniers jours → charge perçue cumulée)

**Entrées utilisateur (optionnelles)** :

- Énergie ressentie (1-5)
- Humeur (3 états : 🙂 😐 😴)

**Sortie** : `ReadinessScore` (0-100) + `ReadinessLevel` (enum : `.low`, `.moderate`, `.high`)

**Formule MVP** (pondération simple, à itérer) :

```
score = 0.35 × sleepScore
      + 0.30 × hrvScore
      + 0.20 × (100 - loadScore)   // charge inversée
      + 0.15 × moodScore
```

Chaque sous-score est normalisé 0-100 via une baseline personnelle (moyenne mobile 14j pour HRV, 7j pour sommeil).

### 4.3 Session Recommender — logique

| ReadinessLevel | Type proposé | Durée | Intensité |
| --- | --- | --- | --- |
| `.low` (0-40) | Cross training mobilité/core OU marche active | 10-15 min | Z1 |
| `.moderate` (41-70) | Cross training full body OU footing | 20 min | Z2 |
| `.high` (71-100) | Cross training HIIT OU run tempo | 25-30 min | Z3 |

L'utilisateur peut forcer un type (bouton « Autre séance » → switch cross ↔ run).

### 4.4 Structure d'une séance

```swift
struct WorkoutSession {
    let id: UUID
    let type: WorkoutType           // .hybrid (défaut) | .runOnly | .crossOnly
    let template: WorkoutTemplate   // cf. section 4.5
    let blocks: [WorkoutBlock]
    let targetDuration: TimeInterval
    let intensityZone: IntensityZone
}

struct WorkoutBlock {
    let name: String                // "Échauffement", "Circuit 1", "Burpees", etc.
    let kind: BlockKind             // .warmup | .run | .exercise | .cooldown
    let duration: TimeInterval
    let exercise: Exercise?         // nil si kind == .run
    let targetPace: PaceRange?      // uniquement si kind == .run
    let targetHRZone: HRZone?
}

enum BlockKind {
    case warmup     // jogging Z2
    case run        // course à intensité cible
    case exercise   // bloc cross training 30s
    case cooldown   // récup libre
}
```

### 4.5 Séance de référence (template hybride Z3-Z4)

Cette structure, validée par test utilisateur, sert de template canonique pour le niveau `.high`. Elle s'inspire directement du format Workouts d'Apple (intervalles) et doit être reproductible par le `WorkoutLibrary`.

**Structure (≈ 28 min total)** :

| Bloc | Type | Durée | Zone FC |
| --- | --- | --- | --- |
| Échauffement | Jogging | 10:00 | Z2 (~135 bpm) |
| Chaise | Exercice statique | 0:30 | Z2 |
| Jumping jack | Cardio dynamique | 0:30 | Z2-Z3 |
| Mountain climber | Cardio + core | 0:30 | Z3 |
| Planche sur les coudes | Gainage | 0:30 | Z3 |
| Squats | Bas du corps | 0:30 | Z3 |
| Burpees | Full body explosif | 0:30 | Z3-Z4 |
| Fentes (jambe 1) | Bas du corps | 0:30 | Z3 |
| Fentes (jambe 2) | Bas du corps | 0:30 | Z3 |
| Sauts dynamiques | Pliométrie | 0:30 | Z4 |
| Jogging intercalé | Run tempo | 5:00 | Z4 (~162 bpm) |
| **Répétition du circuit** (9 exercices × 0:30) | Circuit 2 | 4:30 | Z4 (~165-169 bpm) |
| Jogging final | Run tempo | 5:00 | Z4 |
| Libre / récup | Cooldown | 0:10+ | Z2 |

**Exercices du catalogue minimum** (9 pour ce template) :

- Chaise, Jumping jack, Mountain climber, Planche sur les coudes, Squats, Burpees, Fentes, Sauts dynamiques

**Principes de conception du circuit** :

- Alternance muscles sollicités (jambes → core → jambes → full body)
- Exercices sans matériel, réalisables en intérieur sur 1 m²
- Progression : FC augmente à chaque itération du circuit (fatigue cumulée attendue)
- Le jogging intercalé sert de **transition active** et de boost cardio, pas de récupération

**Impl. `WorkoutTemplate`** :

```swift
enum WorkoutTemplate {
    case hybridLight     // Z1, 10-15 min, 1 circuit allégé
    case hybridModerate  // Z2, 20 min, 1 circuit + run court
    case hybridIntense   // Z3-Z4, 25-30 min, 2 circuits + runs intercalés
    case runOnly         // fallback user-forced
    case crossOnly       // fallback user-forced
}
```

### 4.6 Catalogue d'exercices (30)

Catalogue minimal v1 pour composer les séances hybrides. Les 9 exercices ★ constituent le template de référence ; les 21 autres permettent d'introduire de la variété entre les séances et d'adapter à la readiness.

**Bas du corps (8)**

| Exercice | Intensité | Notes |
| --- | --- | --- |
| ★ Squats | Z3 | Fondamental, quadri/fessiers |
| ★ Fentes alternées | Z3 | Unilatéral, équilibre |
| ★ Chaise (statique dos au mur) | Z2 | Isométrique, tient la posture |
| Fentes sautées | Z4 | Version pliométrique des fentes |
| Squats sautés | Z4 | Cardio + bas du corps |
| Pont fessier (glute bridge) | Z2 | Récup active, fessiers |
| Step-ups (sur chaise/marche) | Z3 | Demande un support |
| Wall sit lateral walk | Z3 | Chaise + déplacement, quadri ++ |

**Haut du corps (5)**

| Exercice | Intensité | Notes |
| --- | --- | --- |
| Pompes | Z3 | Classique, pectoraux/triceps |
| Pompes genoux | Z2 | Version régressée pour low readiness |
| Pompes diamant | Z3 | Triceps focus |
| Dips sur chaise | Z3 | Triceps, demande support |
| Pike push-ups | Z3 | Épaules, progression vers handstand |

**Core / Gainage (6)**

| Exercice | Intensité | Notes |
| --- | --- | --- |
| ★ Planche sur les coudes | Z2-Z3 | Isométrique classique |
| ★ Mountain climber | Z3 | Cardio + core dynamique |
| Planche latérale | Z2 | Obliques |
| Crunchs | Z2 | Abdos haut |
| Dead bug | Z2 | Stabilité, low intensité |
| Russian twists | Z3 | Obliques dynamiques |

**Full body explosif / cardio (6)**

| Exercice | Intensité | Notes |
| --- | --- | --- |
| ★ Burpees | Z4 | Full body explosif, HR++ |
| ★ Jumping jacks | Z2-Z3 | Échauffement ou circuit |
| ★ Sauts dynamiques (squat jumps) | Z4 | Pliométrie pure |
| High knees (montées de genoux) | Z3 | Cardio en place |
| Skater jumps (sauts patineurs) | Z3 | Latéral, coordination |
| Tuck jumps (sauts groupés) | Z4 | Max intensité |

**Mobilité / Récupération (5) — pour readiness `.low`**

| Exercice | Intensité | Notes |
| --- | --- | --- |
| Rotation hanches | Z1 | Mobilité dynamique |
| Inchworm (chenille) | Z1-Z2 | Mobilité globale + core doux |
| Cat-cow (chat/vache) | Z1 | Mobilité colonne |
| Étirement dynamique jambes | Z1 | Échauffement léger |
| Shoulder taps en planche | Z2 | Core stable, peu d'impact |

**Répartition par template** :

- `hybridLight` (readiness basse) : pioche principalement dans Mobilité + core low + pompes genoux + pont fessier
- `hybridModerate` : mix des 9 ★ + alternatives (skater jumps, pompes, planche latérale)
- `hybridIntense` : les 9 ★ de la séance de référence + variations explosives (squats sautés, burpees, tuck jumps)

**Modèle Swift** :

```swift
struct Exercise: Codable, Identifiable {
    let id: String                  // ex: "squat_jump"
    let name: String                // localisé
    let category: ExerciseCategory  // .lower | .upper | .core | .explosive | .mobility
    let intensityRange: [IntensityZone]  // [.z3, .z4]
    let requiresSupport: Bool       // chaise, marche, mur
    let defaultDuration: TimeInterval  // 30s par défaut
}
```

### 4.7 Proposition de prolongation

Déclenchée quand `elapsedTime >= targetDuration` :

- Vibration haptique légère (Watch)
- Écran modal (iPhone et Watch) : « Encore motivé ? »
- 3 options : `+10 min` / `+20 min` / `Terminer`
- Si `+10` ou `+20` → génération d'un bloc additionnel dans la même zone d'intensité (jamais supérieure, pour éviter la blessure sur fatigue)
- Boucle possible 2 fois max (garde-fou)

---

## 5. Architecture technique

### 5.1 Stack

- **Langage** : Swift 5.9+
- **UI** : SwiftUI (iOS + watchOS) — composants natifs uniquement (pas de design system custom, pas de librairie UI tierce)
- **Icônes** : SF Symbols (aucun asset d'icône custom au MVP)
- **Persistance** : SwiftData (iOS 17+)
- **Santé** : HealthKit
- **Exercice natif** : WorkoutKit (iOS 17+/watchOS 10+) pour l'export optionnel vers l'app Workout d'Apple
- **Sync iPhone ↔ Watch** : WatchConnectivity + SharedModel via App Group
- **Audio guidage** : AVSpeechSynthesizer (MVP), TTS système
- **Tests** : Swift Testing (unit) + XCTest (UI)
- **Analytics** : aucun tiers pour MVP (logs locaux uniquement)
- **Dépendances tierces** : **aucune** au MVP. Si un besoin émerge, priorité absolue à chercher un équivalent natif avant d'ajouter un package.

### 5.2 Structure du projet Xcode

```
FlowTraining/
├── FlowTraining.xcodeproj
├── Shared/                         # Code commun iOS + watchOS
│   ├── Models/
│   │   ├── WorkoutSession.swift
│   │   ├── WorkoutBlock.swift
│   │   ├── Exercise.swift
│   │   ├── ReadinessScore.swift
│   │   └── MoodEntry.swift
│   ├── Services/
│   │   ├── HealthKitService.swift
│   │   ├── ReadinessEngine.swift
│   │   ├── SessionRecommender.swift
│   │   └── WorkoutLibrary.swift
│   └── Resources/
│       └── exercises.json          # Catalogue local
├── iOS/
│   ├── FlowTrainingApp.swift
│   ├── Views/
│   │   ├── HomeView.swift
│   │   ├── MoodCheckInView.swift
│   │   ├── SessionProposalView.swift
│   │   ├── WorkoutPlayerView.swift
│   │   ├── ExtensionPromptView.swift
│   │   └── HistoryView.swift
│   └── ViewModels/
│       ├── HomeViewModel.swift
│       └── WorkoutPlayerViewModel.swift
├── watchOS/
│   ├── FlowTrainingWatchApp.swift
│   ├── Views/
│   │   ├── WatchHomeView.swift
│   │   ├── WatchWorkoutView.swift
│   │   └── WatchExtensionPromptView.swift
│   └── ViewModels/
│       └── WatchWorkoutViewModel.swift
└── Tests/
    ├── ReadinessEngineTests.swift
    └── SessionRecommenderTests.swift
```

### 5.3 Permissions (Info.plist)

```xml
<key>NSHealthShareUsageDescription</key>
<string>Flow Training lit tes données de sommeil, HRV et activité pour adapter les séances à ton état du moment.</string>

<key>NSHealthUpdateUsageDescription</key>
<string>Flow Training enregistre tes séances dans Santé pour garder un historique unifié.</string>

<key>NSMotionUsageDescription</key>
<string>Flow Training utilise le mouvement pour détecter la cadence de course.</string>
```

### 5.4 HealthKit — types requis

**Lecture** :

- `HKQuantityType(.heartRateVariabilitySDNN)`
- `HKCategoryType(.sleepAnalysis)`
- `HKQuantityType(.heartRate)`
- `HKQuantityType(.activeEnergyBurned)`
- `HKQuantityType(.distanceWalkingRunning)`
- `HKWorkoutType.workoutType()`

**Écriture** :

- `HKWorkoutType.workoutType()` (via `HKWorkoutBuilder`)
- `HKQuantityType(.activeEnergyBurned)`
- `HKQuantityType(.heartRate)` (série temporelle de la séance)

### 5.5 watchOS — Workout Session

Utilisation de `HKWorkoutSession` + `HKLiveWorkoutBuilder` pour :

- démarrer une session native reconnue par le système (background, HR continu)
- capturer HR en live et le mettre à jour dans l'UI
- gérer les transitions pause/reprise via contrôles système

```swift
// watchOS/ViewModels/WatchWorkoutViewModel.swift — squelette
import HealthKit

@MainActor
final class WatchWorkoutViewModel: NSObject, ObservableObject {
    @Published var currentHeartRate: Double = 0
    @Published var elapsedTime: TimeInterval = 0
    @Published var currentBlock: WorkoutBlock?

    private let healthStore = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?

    func startWorkout(for session: WorkoutSession) {
        let config = HKWorkoutConfiguration()
        config.activityType = session.type == .running ? .running : .functionalStrengthTraining
        config.locationType = .unknown
        // instancier session + builder, démarrer collection
    }
}
```

### 5.6 Sync iPhone ↔ Watch

- Démarrage depuis iPhone → envoie `WorkoutSession` sérialisée via `WCSession.transferUserInfo`
- Démarrage depuis Watch → Watch gère tout et envoie le résumé final à l'iPhone en fin de séance
- État en cours (bloc actif, elapsed) synchronisé toutes les 30s ou sur transition de bloc

### 5.7 Stratégie d'exécution hybride (architecture retenue)

Deux modes d'exécution possibles pour une même `WorkoutSession`. L'utilisateur choisit dans les réglages (défaut : **mode natif Flow**).

**Mode 1 — Natif Flow (défaut)** :

- Le `WatchWorkoutViewModel` pilote la séance avec `HKWorkoutSession` + `HKLiveWorkoutBuilder`
- `activityType` = `.mixedCardio` (ou `.running` si séance run-only)
- UI maison sur iPhone et Watch : transitions de blocs, labels d'exercices, haptiques, prolongation dynamique
- Écriture du workout final dans HealthKit via `HKWorkoutBuilder`
- **Pourquoi** : contrôle total de l'UX Flow (check-in humeur, proposition de prolongation, ton « sport léger »)

**Mode 2 — Export vers Workout d'Apple (optionnel)** :

- Bouton « Envoyer vers Apple Workouts » sur l'écran de proposition de séance
- Utilise WorkoutKit pour composer un `CustomWorkout` avec warmup + blocs nommés + cooldown
- L'utilisateur exécute la séance dans l'app Workout d'Apple (UI native, anneaux d'activité, etc.)
- **Perte** : pas de prolongation dynamique, pas de coaching audio Flow, labels texte seulement
- **Gain** : intégration native parfaite pour les utilisateurs attachés à l'écosystème Workout/Fitness

**Impl. WorkoutKit (Mode 2)** :

```swift
import WorkoutKit

func exportToAppleWorkout(_ session: WorkoutSession) throws -> CustomWorkout {
    let blocks = session.blocks.map { block -> IntervalBlock in
        let step = IntervalStep(.work, step: WorkoutStep(
            goal: .time(block.duration, .seconds),
            displayName: block.name  // "Burpees", "Jogging", etc.
        ))
        return IntervalBlock(steps: [step], iterations: 1)
    }
    return CustomWorkout(
        activity: .mixedCardio,
        displayName: "Flow \(session.template)",
        warmup: nil,  // déjà inclus dans blocks
        blocks: blocks,
        cooldown: nil
    )
}
```

> **MVP** : livrer uniquement le Mode 1. Le Mode 2 est un P1 (post-release) pour élargir l'audience sans diluer la vision produit.
> 

---

## 6. Roadmap d'implémentation (pour Cursor)

### Sprint 0 — Setup (0,5 jour)

- [ ]  Créer projet Xcode multiplateforme iOS + watchOS
- [ ]  Configurer App Group partagé
- [ ]  Ajouter capabilities HealthKit et Background Modes (workout processing)
- [ ]  Configurer SwiftData store partagé
- [ ]  Mettre en place la structure de dossiers (§ 5.2)

### Sprint 1 — Data & Services (2 jours)

- [ ]  Modèles `WorkoutSession`, `WorkoutBlock`, `Exercise`, `ReadinessScore`
- [ ]  `HealthKitService` : demande d'autorisation + lecteurs (sommeil, HRV, activité)
- [ ]  `ReadinessEngine` : implémentation formule MVP + tests unitaires
- [ ]  Catalogue `exercises.json` (base minimum : 9 exercices du template hybride — Chaise, Jumping jack, Mountain climber, Planche sur les coudes, Squats, Burpees, Fentes, Sauts dynamiques — puis extension à ≈ 30 exercices)
- [ ]  `WorkoutLibrary` : génération de séances à partir du catalogue

### Sprint 2 — iOS UI (3 jours)

- [ ]  `HomeView` avec readiness + bouton « Démarrer »
- [ ]  `MoodCheckInView` (barre énergie + emojis)
- [ ]  `SessionProposalView` (carte séance + actions)
- [ ]  `WorkoutPlayerView` (timer, bloc actif, HR live, audio TTS)
- [ ]  `ExtensionPromptView` (modal fin de séance)
- [ ]  `HistoryView` (liste simple SwiftData)

### Sprint 3 — watchOS UI (2 jours)

- [ ]  `WatchHomeView` avec readiness et démarrage rapide
- [ ]  `WatchWorkoutView` avec HR live, minuteur, transition de blocs
- [ ]  Gestion `HKWorkoutSession` + `HKLiveWorkoutBuilder`
- [ ]  Haptiques sur transition de bloc et fin de séance
- [ ]  `WatchExtensionPromptView`

### Sprint 4 — Sync & Persistance (1,5 jour)

- [ ]  `WCSession` setup iOS ↔ watchOS
- [ ]  Sauvegarde workout dans HealthKit via `HKWorkoutBuilder`
- [ ]  Historique local SwiftData synchronisé avec HealthKit

### Sprint 5 — Polish & Tests (2 jours)

- [ ]  Tests unitaires `ReadinessEngine` et `SessionRecommender`
- [ ]  Tests d'intégration HealthKit (mock + device)
- [ ]  Empty states et error handling (permissions refusées, pas de HRV disponible, etc.)
- [ ]  Accessibilité (VoiceOver, Dynamic Type)
- [ ]  Onboarding minimal (3 écrans : bienvenue / permissions / prêt)

**Total estimé** : ≈ 11 jours de dev

---

## 7. Edge cases & gestion d'erreurs

| Cas | Comportement |
| --- | --- |
| Aucune donnée HRV disponible | Readiness basé sur sommeil + mood uniquement ; fallback score 60 si tout manque |
| Permissions HealthKit refusées | App fonctionne en mode « manuel » (utilisateur choisit type/durée) |
| Pas d'Apple Watch | App fonctionne sur iPhone seul (HR absent, timer + audio OK) |
| Séance interrompue (appel, crash) | Reprise possible si < 5 min, sinon résumé partiel sauvegardé |
| Utilisateur prolonge 2x puis s'arrête | Séance clôturée normalement, HealthKit reçoit la durée totale réelle |
| Readiness très bas + utilisateur insiste pour HIIT | Warning « Ton corps semble fatigué, préfère Z2 ? » mais respect du choix |

---

## 8. Metrics (post-MVP)

Mesurer **l'alignement avec la vision « sport léger »** :

- Taux d'ouverture → démarrage séance (target > 70%)
- Taux de prolongation (indicateur de plaisir, target > 30%)
- Distribution des durées réelles (idéalement étalée, pas centrée sur 10 min)
- Rétention D7/D30
- Fréquence d'utilisation : **variable attendue** — pas d'objectif de régularité

---

## 9. Questions ouvertes à trancher

1. **Audio guidance** : TTS système suffisant au MVP, ou enregistrer des voix réelles dès V1 ?
2. **Offline complet** : tout doit-il fonctionner sans réseau ? (recommandé : oui)
3. **iCloud sync** : nécessaire au MVP ou V2 ?
4. **Catalogue d'exercices** : 30 suffisent-ils, ou viser 60-80 pour éviter la répétition ?
5. **Personnalisation** : faut-il demander au départ les préférences (vélo appart, pas de saut, etc.) ou dériver de l'usage ?

---

## 10. Annexes — Prompts Cursor suggérés

Pour accélérer l'implémentation, voici des prompts prêts à coller dans Cursor :

**Créer le ReadinessEngine** :

> Implémente `ReadinessEngine.swift` avec la formule de la section 4.2 du PRD. Inclus normalisation par baseline personnelle (moyenne mobile) et tests unitaires dans `ReadinessEngineTests.swift`. Utilise des mocks pour HealthKit.
> 

**Créer le Workout Player watchOS** :

> Implémente `WatchWorkoutViewModel` utilisant `HKWorkoutSession` et `HKLiveWorkoutBuilder` pour démarrer une séance. Publie `currentHeartRate`, `elapsedTime`, `currentBlock`. Gère les transitions de blocs avec haptiques. Référence : section 5.5 du PRD.
> 

**Créer la sync WCSession** :

> Implémente un `ConnectivityService` utilisant WCSession pour synchroniser `WorkoutSession` entre iPhone et Watch. Gère les deux sens (démarrage iPhone → Watch et Watch → iPhone). Utilise `transferUserInfo` pour la session initiale et `sendMessage` pour les mises à jour live (elapsed, bloc actif).
> 

---

*Fin du PRD v0.1. Ce document est vivant — itérer sur la base des retours de dev et des premiers tests utilisateurs.*