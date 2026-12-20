pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    property var anims: null

    // pixel art
    readonly property var metal: ({ a: "#e6e6ee", b: "#a8a8b4", c: "#6a6a78" })
    readonly property var anchor: ({
        rows: [
            "ccccccc",
            "cbbabbc",
            ".cbbbc.",
            "..b.b..",
            "..b.b..",
            "...c..."
        ],
        ropeCol: 3
    })
    readonly property var hook: ({
        rows: [
            "..bbb.",
            "..b.b.",
            "..bbb.",
            "...a..",
            "...a..",
            "...a..",
            "b..a..",
            "bc.a..",
            "b..b..",
            ".cbc.."
        ],
        lineCol: 3,
        point: { x: 0, y: 6 }
    })

    // general
    property alias mainMonitor: adapter.mainMonitor
    property alias pixelScale: adapter.pixelScale
    property alias barHeightFallback: adapter.barHeightFallback
    property alias mapDelayMs: adapter.mapDelayMs
    property alias windowPollMs: adapter.windowPollMs
    property alias fadeInMs: adapter.fadeInMs
    property alias fadeOutMs: adapter.fadeOutMs
    property alias leaveLiftPx: adapter.leaveLiftPx
    property alias enterLiftPx: adapter.enterLiftPx

    // placement
    property alias mainWeight: adapter.mainWeight
    property alias sideWeight: adapter.sideWeight
    property alias weightBar: adapter.weightBar
    property alias weightTop: adapter.weightTop
    property alias weightBottom: adapter.weightBottom
    property alias weightFloor: adapter.weightFloor
    property alias weightFloorPeek: adapter.weightFloorPeek
    property alias barAvoidLeft: adapter.barAvoidLeft
    property alias barAvoidCenter: adapter.barAvoidCenter
    property alias barAvoidRight: adapter.barAvoidRight
    property alias minWindowWidth: adapter.minWindowWidth
    property alias minWindowHeight: adapter.minWindowHeight
    property alias windowMargin: adapter.windowMargin
    property alias allowFloating: adapter.allowFloating
    property alias stayMinSec: adapter.stayMinSec
    property alias stayMaxSec: adapter.stayMaxSec
    property alias mainStayFactor: adapter.mainStayFactor

    // sleep
    property alias sleepAfterMinSec: adapter.sleepAfterMinSec
    property alias sleepAfterMaxSec: adapter.sleepAfterMaxSec
    property alias napMinSec: adapter.napMinSec
    property alias napMaxSec: adapter.napMaxSec
    property alias userIdleSec: adapter.userIdleSec

    // walking
    property alias walkEveryMinSec: adapter.walkEveryMinSec
    property alias walkEveryMaxSec: adapter.walkEveryMaxSec
    property alias walkChance: adapter.walkChance
    property alias walkMinPx: adapter.walkMinPx
    property alias walkMaxPx: adapter.walkMaxPx
    property alias walkSpeed: adapter.walkSpeed
    property alias walkFacesLeft: adapter.walkFacesLeft
    property alias standMinSec: adapter.standMinSec
    property alias standMaxSec: adapter.standMaxSec

    // sensors
    property alias musicPlayers: adapter.musicPlayers
    property alias cpuPollMs: adapter.cpuPollMs
    property alias cpuHotPercent: adapter.cpuHotPercent
    property alias cpuHotSec: adapter.cpuHotSec

    // dancing
    property alias danceEveryMinSec: adapter.danceEveryMinSec
    property alias danceEveryMaxSec: adapter.danceEveryMaxSec
    property alias danceChance: adapter.danceChance
    property alias danceMinSec: adapter.danceMinSec
    property alias danceMaxSec: adapter.danceMaxSec
    property alias danceStartMinSec: adapter.danceStartMinSec
    property alias danceStartMaxSec: adapter.danceStartMaxSec

    // sneezing
    property alias sneezeEnabled: adapter.sneezeEnabled
    property alias sneezeEveryMinMin: adapter.sneezeEveryMinMin
    property alias sneezeEveryMaxMin: adapter.sneezeEveryMaxMin

    // tickling
    property alias tickleEnabled: adapter.tickleEnabled
    property alias tickleSwipes: adapter.tickleSwipes
    property alias tickleWindowMs: adapter.tickleWindowMs
    property alias tickleSpeed: adapter.tickleSpeed
    property alias tickleMinSec: adapter.tickleMinSec
    property alias tickleMaxSec: adapter.tickleMaxSec
    property alias tickleCooldownSec: adapter.tickleCooldownSec

    // fishing
    property alias fishEnabled: adapter.fishEnabled
    property alias fishEveryMinMin: adapter.fishEveryMinMin
    property alias fishEveryMaxMin: adapter.fishEveryMaxMin
    property alias fishMinSec: adapter.fishMinSec
    property alias fishMaxSec: adapter.fishMaxSec
    property alias fishLineMinPx: adapter.fishLineMinPx
    property alias fishLineMaxPx: adapter.fishLineMaxPx
    property alias fishLineSpeed: adapter.fishLineSpeed
    property alias fishBiteChance: adapter.fishBiteChance
    property alias fishWeights: adapter.fishWeights

    // pebbles
    property alias pebbleEnabled: adapter.pebbleEnabled
    property alias pebbleChance: adapter.pebbleChance
    property alias pebbleMinSec: adapter.pebbleMinSec
    property alias pebbleMaxSec: adapter.pebbleMaxSec
    property alias pebbleFoundChance: adapter.pebbleFoundChance

    // rappelling
    property alias rappelEnabled: adapter.rappelEnabled
    property alias rappelEveryMinMin: adapter.rappelEveryMinMin
    property alias rappelEveryMaxMin: adapter.rappelEveryMaxMin
    property alias rappelMinPx: adapter.rappelMinPx
    property alias rappelMaxPx: adapter.rappelMaxPx
    property alias rappelSpeed: adapter.rappelSpeed
    property alias rappelClimbSpeed: adapter.rappelClimbSpeed
    property alias rappelHangMinSec: adapter.rappelHangMinSec
    property alias rappelHangMaxSec: adapter.rappelHangMaxSec
    property alias rappelTopRowPx: adapter.rappelTopRowPx
    property alias rappelGapMaxPx: adapter.rappelGapMaxPx
    property alias rappelSidePx: adapter.rappelSidePx

    // cursor fishing
    property alias cursorFishEnabled: adapter.cursorFishEnabled
    property alias cursorFishIdleSec: adapter.cursorFishIdleSec
    property alias cursorFishMinDepth: adapter.cursorFishMinDepth
    property alias cursorFishTopPx: adapter.cursorFishTopPx
    property alias cursorFishDropPx: adapter.cursorFishDropPx
    property alias cursorFishReelSpeed: adapter.cursorFishReelSpeed
    property alias cursorBiteIdleSec: adapter.cursorBiteIdleSec
    property alias cursorBiteRadius: adapter.cursorBiteRadius

    // cursor prank
    property alias prankEnabled: adapter.prankEnabled
    property alias prankCooldownMin: adapter.prankCooldownMin
    property alias prankChance: adapter.prankChance
    property alias prankPollSec: adapter.prankPollSec
    property alias prankStillSec: adapter.prankStillSec
    property alias prankMaxDist: adapter.prankMaxDist
    property alias prankSneakSpeed: adapter.prankSneakSpeed
    property alias prankCarrySpeed: adapter.prankCarrySpeed
    property alias prankCarryMinPx: adapter.prankCarryMinPx
    property alias prankCarryMaxPx: adapter.prankCarryMaxPx
    property alias prankFollowMs: adapter.prankFollowMs

    FileView {
        path: Quickshell.shellPath("Golem/config.json")
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: adapter

            property string mainMonitor: "eDP-1"
            property int pixelScale: 2
            property int barHeightFallback: 60
            property int mapDelayMs: 500
            property int windowPollMs: 250
            property int fadeInMs: 250
            property int fadeOutMs: 450
            property int leaveLiftPx: 60
            property int enterLiftPx: 40

            property int mainWeight: 1
            property int sideWeight: 3
            property int weightBar: 2
            property int weightTop: 2
            property int weightBottom: 1
            property int weightFloor: 1
            property int weightFloorPeek: 1
            property int barAvoidLeft: 390
            property int barAvoidCenter: 110
            property int barAvoidRight: 345
            property int minWindowWidth: 200
            property int minWindowHeight: 120
            property int windowMargin: 40
            property bool allowFloating: true
            property int stayMinSec: 180
            property int stayMaxSec: 600
            property real mainStayFactor: 0.5

            property int sleepAfterMinSec: 120
            property int sleepAfterMaxSec: 300
            property int napMinSec: 300
            property int napMaxSec: 900
            property int userIdleSec: 300

            property int walkEveryMinSec: 20
            property int walkEveryMaxSec: 60
            property real walkChance: 0.7
            property int walkMinPx: 30
            property int walkMaxPx: 140
            property int walkSpeed: 28
            property bool walkFacesLeft: true
            property int standMinSec: 3
            property int standMaxSec: 8

            property var musicPlayers: ["spotify"]
            property int cpuPollMs: 2000
            property int cpuHotPercent: 80
            property int cpuHotSec: 10

            property int danceEveryMinSec: 30
            property int danceEveryMaxSec: 90
            property real danceChance: 0.8
            property int danceMinSec: 10
            property int danceMaxSec: 30
            property int danceStartMinSec: 2
            property int danceStartMaxSec: 6

            property bool sneezeEnabled: true
            property int sneezeEveryMinMin: 30
            property int sneezeEveryMaxMin: 60

            property bool tickleEnabled: true
            property int tickleSwipes: 4
            property int tickleWindowMs: 1500
            property int tickleSpeed: 2500
            property int tickleMinSec: 1
            property int tickleMaxSec: 2
            property int tickleCooldownSec: 10

            property bool fishEnabled: true
            property int fishEveryMinMin: 2
            property int fishEveryMaxMin: 2
            property int fishMinSec: 60
            property int fishMaxSec: 180
            property int fishLineMinPx: 40
            property int fishLineMaxPx: 120
            property int fishLineSpeed: 250
            property real fishBiteChance: 0.4
            property var fishWeights: ({"trout": 50, "goldfish": 30, "stonefish": 15, "glowfish": 5})

            property bool pebbleEnabled: true
            property real pebbleChance: 0.15
            property int pebbleMinSec: 5
            property int pebbleMaxSec: 15
            property real pebbleFoundChance: 0.5

            property bool rappelEnabled: true
            property int rappelEveryMinMin: 90
            property int rappelEveryMaxMin: 150
            property int rappelMinPx: 100
            property int rappelMaxPx: 300
            property int rappelSpeed: 20
            property int rappelClimbSpeed: 30
            property int rappelHangMinSec: 10
            property int rappelHangMaxSec: 30
            property int rappelTopRowPx: 40
            property int rappelGapMaxPx: 60
            property int rappelSidePx: 8

            property bool cursorFishEnabled: true
            property int cursorFishIdleSec: 20
            property int cursorFishMinDepth: 30
            property int cursorFishTopPx: 12
            property int cursorFishDropPx: 80
            property int cursorFishReelSpeed: 160
            property int cursorBiteIdleSec: 5
            property int cursorBiteRadius: 80

            property bool prankEnabled: true
            property int prankCooldownMin: 120
            property real prankChance: 0.03
            property int prankPollSec: 3
            property int prankStillSec: 20
            property int prankMaxDist: 150
            property int prankSneakSpeed: 25
            property int prankCarrySpeed: 80
            property int prankCarryMinPx: 100
            property int prankCarryMaxPx: 250
            property int prankFollowMs: 50
        }
    }

    FileView {
        path: Quickshell.shellPath("Golem/assets/anims.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: anims = JSON.parse(text())
    }
}
