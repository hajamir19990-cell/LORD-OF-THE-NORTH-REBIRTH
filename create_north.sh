#!/data/data/com.termux/files/usr/bin/bash

set -eu

ROOT="$HOME/LORD-OF-THE-NORTH-REBIRTH"

if [ -e "$ROOT" ]; then
    echo "Project already exists:"
    echo "$ROOT"
    echo "No files were overwritten."
    exit 1
fi

mkdir -p "$ROOT"
cd "$ROOT"

JAVA_DIR="app/src/main/java/com/amirreza/northrebirth"

mkdir -p "$JAVA_DIR"
mkdir -p app/src/main/res/values
mkdir -p .github/workflows

echo "Creating LORD OF THE NORTH REBIRTH..."

# ==========================
# GRADLE SETTINGS
# ==========================

cat > settings.gradle <<'EOF'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(
        RepositoriesMode.FAIL_ON_PROJECT_REPOS
    )
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "LordOfTheNorthRebirth"

include ':app'
EOF

cat > build.gradle <<'EOF'
plugins {
    id 'com.android.application' version '8.7.3' apply false
}
EOF

cat > gradle.properties <<'EOF'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=false
android.nonTransitiveRClass=true
EOF

cat > app/build.gradle <<'EOF'
plugins {
    id 'com.android.application'
}

android {
    namespace 'com.amirreza.northrebirth'
    compileSdk 35

    defaultConfig {
        applicationId "com.amirreza.northrebirth"
        minSdk 24
        targetSdk 35

        versionCode 1
        versionName "0.1.0"
    }

    buildTypes {
        debug {
            minifyEnabled false
        }

        release {
            minifyEnabled false
        }
    }

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
}
EOF

# ==========================
# MANIFEST
# ==========================

cat > app/src/main/AndroidManifest.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>

<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-feature
        android:glEsVersion="0x00020000"
        android:required="true"/>

    <application
        android:allowBackup="false"
        android:label="Lord of the North"
        android:hardwareAccelerated="true"
        android:theme="@style/GameTheme">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:screenOrientation="sensorLandscape"
            android:configChanges="orientation|screenSize|keyboardHidden">

            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>

        </activity>

    </application>

</manifest>
EOF

cat > app/src/main/res/values/styles.xml <<'EOF'
<resources>

    <style name="GameTheme"
        parent="@android:style/Theme.Material.NoActionBar">

        <item name="android:windowFullscreen">true</item>
        <item name="android:windowNoTitle">true</item>
        <item name="android:windowBackground">#101923</item>
        <item name="android:colorAccent">#D2B477</item>
        <item name="android:fontFamily">serif</item>

    </style>

</resources>
EOF

# ==========================
# MAIN ACTIVITY
# ==========================

cat > "$JAVA_DIR/MainActivity.java" <<'EOF'
package com.amirreza.northrebirth;

import android.app.Activity;
import android.os.Bundle;
import android.opengl.GLSurfaceView;
import android.view.View;
import android.view.WindowManager;
import android.widget.FrameLayout;

public final class MainActivity extends Activity {

    private GLSurfaceView surface;
    private GameState game;
    private GameHud hud;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);

        getWindow().addFlags(
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        );

        fullscreen();

        game = new GameState(this);

        surface = new GLSurfaceView(this);
        surface.setEGLContextClientVersion(2);
        surface.setPreserveEGLContextOnPause(true);
        surface.setRenderer(new NorthRenderer(game));

        hud = new GameHud(this, game);

        FrameLayout root = new FrameLayout(this);

        root.addView(surface);
        root.addView(hud);

        setContentView(root);
    }

    private void fullscreen() {
        getWindow().getDecorView().setSystemUiVisibility(
            View.SYSTEM_UI_FLAG_FULLSCREEN
            | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
            | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
            | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
            | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
            | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
        );
    }

    @Override
    public void onWindowFocusChanged(boolean focus) {
        super.onWindowFocusChanged(focus);

        if (focus) fullscreen();
    }

    @Override
    protected void onPause() {
        hud.stopLoop();

        synchronized (game) {
            game.releaseControls();
            game.save();
        }

        surface.onPause();

        super.onPause();
    }

    @Override
    protected void onResume() {
        super.onResume();

        fullscreen();

        surface.onResume();
        hud.startLoop();
    }

    @Override
    public void onBackPressed() {
        synchronized (game) {
            if (game.screen == GameState.MENU) {
                finish();
            } else {
                game.back();
            }
        }
    }
}
EOF

# ==========================
# WORLD DATA
# ==========================

cat > "$JAVA_DIR/World.java" <<'EOF'
package com.amirreza.northrebirth;

import java.util.ArrayList;
import java.util.Random;

public final class World {

    static final class Object3D {
        final int type;
        final float x, z, width, depth, height;

        Object3D(
            int type,
            float x,
            float z,
            float width,
            float depth,
            float height
        ) {
            this.type = type;
            this.x = x;
            this.z = z;
            this.width = width;
            this.depth = depth;
            this.height = height;
        }
    }

    static final int HOUSE = 1;
    static final int TREE = 2;
    static final int ROCK = 3;
    static final int TOWER = 4;
    static final int WALL = 5;

    final ArrayList<Object3D> objects = new ArrayList<>();

    World() {

        house(-7, 11);
        house(7, 11);

        house(-7, 4);
        house(7, 4);

        house(-7, -3);
        house(7, -3);

        house(-15, 6);
        house(15, 6);

        house(-15, -2);
        house(15, -2);

        tower(-5, -10, 7);
        tower(5, -10, 7);

        wall(-12, -10, 10, 1, 3.1f);
        wall(12, -10, 10, 1, 3.1f);

        tower(-8, -39, 10);
        tower(8, -39, 10);

        wall(-5, -39, 5, 1.4f, 5);
        wall(5, -39, 5, 1.4f, 5);

        wall(-10, -46, 1.5f, 14, 5);
        wall(10, -46, 1.5f, 14, 5);

        wall(0, -53, 21, 1.5f, 5);

        objects.add(
            new Object3D(
                HOUSE, 0, -48, 9, 6, 6
            )
        );

        Random random = new Random(1977);

        for (int i = 0; i < 560; i++) {

            float x = random.nextFloat() * 150 - 75;
            float z = random.nextFloat() * 150 - 75;

            if (Math.abs(x) < 4) continue;

            if (Math.abs(x) < 21 &&
                z > -15 && z < 17) continue;

            if (Math.abs(x) < 15 &&
                z < -33 && z > -57) continue;

            float h = 3 + random.nextFloat() * 4.8f;

            objects.add(
                new Object3D(
                    TREE, x, z, .75f, .75f, h
                )
            );
        }

        for (int i = 0; i < 100; i++) {

            float x = random.nextFloat() * 140 - 70;
            float z = random.nextFloat() * 140 - 70;

            if (Math.abs(x) < 5) continue;

            if (Math.abs(x) < 22 &&
                z > -16 && z < 18) continue;

            if (Math.abs(x) < 15 &&
                z < -33 && z > -57) continue;

            float size = .5f + random.nextFloat() * 1.8f;

            objects.add(
                new Object3D(
                    ROCK, x, z, size, size, size * .7f
                )
            );
        }
    }

    private void house(float x, float z) {
        objects.add(
            new Object3D(HOUSE, x, z, 4.5f, 4.6f, 3)
        );
    }

    private void tower(float x, float z, float height) {
        objects.add(
            new Object3D(TOWER, x, z, 3, 3, height)
        );
    }

    private void wall(
        float x, float z,
        float width, float depth,
        float height
    ) {
        objects.add(
            new Object3D(
                WALL, x, z, width, depth, height
            )
        );
    }

    static float ground(float x, float z) {

        float strength = Math.min(
            1f,
            Math.max(0f, (Math.abs(x) - 18f) / 20f)
        );

        return strength * (
            (float)Math.sin(x * .11f) * 1.4f
            + (float)Math.cos(z * .09f) * 1.2f
            + (float)Math.sin((x + z) * .1f) * .7f
        );
    }

    boolean blocked(float x, float z) {

        if (Math.abs(x) > 72 || Math.abs(z) > 72) {
            return true;
        }

        for (int i = 0; i < objects.size(); i++) {

            Object3D o = objects.get(i);

            float dx = Math.abs(x - o.x);
            float dz = Math.abs(z - o.z);

            if (dx < o.width * .5f + .35f &&
                dz < o.depth * .5f + .35f) {
                return true;
            }
        }

        return false;
    }
}
EOF

# ==========================
# GAMEPLAY AND SAVE SYSTEM
# ==========================

cat > "$JAVA_DIR/GameState.java" <<'EOF'
package com.amirreza.northrebirth;

import android.content.Context;
import android.content.SharedPreferences;

public final class GameState {

    static final int MENU = 0;
    static final int PLAY = 1;
    static final int PAUSE = 2;
    static final int SETTINGS = 3;
    static final int HELP = 4;
    static final int CREDITS = 5;
    static final int DIALOG = 6;
    static final int SHOP = 7;
    static final int INVENTORY = 8;
    static final int DEAD = 9;

    final World world = new World();

    private final SharedPreferences prefs;

    int screen = MENU;
    int previousScreen = MENU;

    float x = 0, z = 13;
    float yaw = 0;
    float facing = 0;
    float pitch = .32f;

    float moveX, moveY;
    float walking;
    float attackTimer;
    float hitTimer;
    float saveTimer;

    float hp = 100;
    float stamina = 100;

    int gold = 20;
    int renown = 0;
    int potions = 2;
    int quest = 0;

    float enemyX = 0;
    float enemyZ = -24;
    float enemyHp = 75;

    float time = 0;

    boolean active;
    boolean snow = true;
    boolean daylightCycle = true;

    String message = "";
    float messageTimer;

    GameState(Context context) {

        prefs = context.getSharedPreferences(
            "north_rebirth_save_v1",
            Context.MODE_PRIVATE
        );

        snow = prefs.getBoolean("snow", true);

        daylightCycle = prefs.getBoolean(
            "daylight", true
        );
    }

    void newGame() {

        x = 0;
        z = 13;

        yaw = 0;
        facing = 0;
        pitch = .32f;

        hp = 100;
        stamina = 100;

        gold = 20;
        renown = 0;
        potions = 2;

        quest = 0;

        enemyX = 0;
        enemyZ = -24;
        enemyHp = 75;

        time = 0;
        attackTimer = 0;
        hitTimer = 0;
        saveTimer = 0;

        active = true;

        releaseControls();

        screen = PLAY;

        notifyPlayer("Ravencrest - The Northern Frontier");

        save();
    }

    boolean hasSave() {
        return prefs.getBoolean("valid", false);
    }

    void save() {

        prefs.edit()
            .putBoolean("snow", snow)
            .putBoolean("daylight", daylightCycle)
            .apply();

        if (!active || hp <= 0) return;

        prefs.edit()
            .putBoolean("valid", true)
            .putFloat("x", x)
            .putFloat("z", z)
            .putFloat("yaw", yaw)
            .putFloat("hp", hp)
            .putFloat("stamina", stamina)
            .putInt("gold", gold)
            .putInt("renown", renown)
            .putInt("potions", potions)
            .putInt("quest", quest)
            .putFloat("enemyX", enemyX)
            .putFloat("enemyZ", enemyZ)
            .putFloat("enemyHp", enemyHp)
            .putFloat("time", time)
            .apply();
    }

    void load() {

        if (!hasSave()) return;

        x = prefs.getFloat("x", 0);
        z = prefs.getFloat("z", 13);

        yaw = prefs.getFloat("yaw", 0);
        facing = yaw;

        hp = prefs.getFloat("hp", 100);
        stamina = prefs.getFloat("stamina", 100);

        gold = prefs.getInt("gold", 20);
        renown = prefs.getInt("renown", 0);
        potions = prefs.getInt("potions", 2);

        quest = prefs.getInt("quest", 0);

        enemyX = prefs.getFloat("enemyX", 0);
        enemyZ = prefs.getFloat("enemyZ", -24);
        enemyHp = prefs.getFloat("enemyHp", 75);

        time = prefs.getFloat("time", 0);

        if (world.blocked(x, z)) {
            x = 0;
            z = 13;
        }

        active = true;
        attackTimer = 0;
        hitTimer = 0;

        releaseControls();

        screen = PLAY;

        notifyPlayer("Journey resumed");
    }

    void releaseControls() {
        moveX = 0;
        moveY = 0;
    }

    void back() {

        releaseControls();

        if (screen == PLAY) {
            screen = PAUSE;
            save();

        } else if (screen == PAUSE) {
            screen = PLAY;

        } else if (screen == SETTINGS ||
                   screen == HELP ||
                   screen == CREDITS) {

            screen = previousScreen;

        } else if (screen == DEAD) {
            screen = MENU;
            active = false;

        } else {
            screen = PLAY;
        }
    }

    void returnToMenu() {
        save();
        releaseControls();

        active = false;
        screen = MENU;
    }

    void notifyPlayer(String text) {
        message = text;
        messageTimer = 3;
    }

    static float distance(
        float x1, float z1,
        float x2, float z2
    ) {
        float dx = x1 - x2;
        float dz = z1 - z2;

        return (float)Math.sqrt(dx * dx + dz * dz);
    }

    String location() {

        if (z < -35 && Math.abs(x) < 16) {
            return "Frostwatch Keep";
        }

        if (z < -13 && Math.abs(x) < 10) {
            return "The Lost Road";
        }

        if (Math.abs(x) > 20) {
            return "Whispering Pines";
        }

        return "Ravencrest";
    }

    String questText() {

        switch (quest) {
            case 0:
                return "Speak with the village guard";

            case 1:
                return "Defeat the bandit on the northern road";

            case 2:
                return "Recover the sealed letter";

            case 3:
                return "Return to the village guard";

            default:
                return "The Missing Courier - Completed";
        }
    }

    String interaction() {

        if (distance(x, z, -2, 5) < 3) {
            return "Talk to guard";
        }

        if (distance(x, z, 2, 1) < 3) {
            return "Trade";
        }

        if (quest == 2 &&
            distance(x, z, 0, -28) < 3) {
            return "Take letter";
        }

        return "Interact";
    }

    void interact() {

        if (screen != PLAY) return;

        releaseControls();

        if (distance(x, z, -2, 5) < 3) {
            screen = DIALOG;
            return;
        }

        if (distance(x, z, 2, 1) < 3) {
            screen = SHOP;
            return;
        }

        if (quest == 2 &&
            distance(x, z, 0, -28) < 3) {

            quest = 3;

            notifyPlayer("Sealed letter recovered");

            save();

            return;
        }

        notifyPlayer("Nothing nearby");
    }

    void dialogueAction() {

        if (quest == 0) {

            quest = enemyHp <= 0 ? 2 : 1;

            notifyPlayer("Quest accepted: The Missing Courier");

        } else if (quest == 3) {

            quest = 4;

            gold += 50;
            renown += 10;

            notifyPlayer("Quest complete: +50 Gold, +10 Renown");
        }

        screen = PLAY;

        save();
    }

    void buyPotion() {

        if (gold < 10) {
            notifyPlayer("Not enough gold");
            return;
        }

        gold -= 10;
        potions++;

        notifyPlayer("Health potion purchased");

        save();
    }

    void usePotion() {

        if (potions <= 0 || hp >= 100) {
            notifyPlayer("Potion cannot be used");
            return;
        }

        potions--;

        hp = Math.min(100, hp + 40);

        notifyPlayer("Health restored");

        save();
    }

    void attack() {

        if (screen != PLAY ||
            attackTimer > 0 ||
            stamina < 15) {
            return;
        }

        attackTimer = .45f;
        stamina -= 15;

        if (enemyHp > 0 &&
            distance(x, z, enemyX, enemyZ) < 2.8f) {

            facing = (float)Math.atan2(
                enemyX - x, z - enemyZ
            );

            enemyHp = Math.max(0, enemyHp - 25);

            if (enemyHp <= 0) {

                gold += 8;

                if (quest == 1) quest = 2;

                notifyPlayer("Bandit defeated: +8 Gold");

                save();
            }
        }
    }

    void update(float dt) {

        if (screen != PLAY) return;

        dt = Math.min(.05f, dt);

        time += dt;
        saveTimer += dt;

        if (saveTimer >= 12) {
            saveTimer = 0;
            save();
        }

        attackTimer = Math.max(0, attackTimer - dt);
        hitTimer = Math.max(0, hitTimer - dt);
        messageTimer = Math.max(0, messageTimer - dt);

        float length = (float)Math.sqrt(
            moveX * moveX + moveY * moveY
        );

        boolean sprinting =
            length > .88f && stamina > 1;

        if (length > .08f) {

            float fx = (float)Math.sin(yaw);
            float fz = -(float)Math.cos(yaw);

            float rx = (float)Math.cos(yaw);
            float rz = (float)Math.sin(yaw);

            float dx = rx * moveX + fx * moveY;
            float dz = rz * moveX + fz * moveY;

            float speed = sprinting ? 5.6f : 3.3f;

            float nx = x + dx * speed * dt;
            float nz = z + dz * speed * dt;

            if (!world.blocked(nx, z)) x = nx;
            if (!world.blocked(x, nz)) z = nz;

            float target = (float)Math.atan2(dx, -dz);

            float diff = (float)Math.atan2(
                Math.sin(target - facing),
                Math.cos(target - facing)
            );

            facing += diff * Math.min(1, dt * 12);

            walking += dt * speed * 2.4f;

            if (sprinting) {
                stamina = Math.max(0, stamina - dt * 7);
            }
        }

        if (!sprinting && attackTimer <= 0) {
            stamina = Math.min(100, stamina + dt * 14);
        }

        if (enemyHp > 0) {

            float d = distance(x, z, enemyX, enemyZ);

            if (d < 10 && d > 1.5f) {

                float nx = enemyX +
                    (x - enemyX) / d * dt * 1.65f;

                float nz = enemyZ +
                    (z - enemyZ) / d * dt * 1.65f;

                if (!world.blocked(nx, enemyZ)) {
                    enemyX = nx;
                }

                if (!world.blocked(enemyX, nz)) {
                    enemyZ = nz;
                }
            }

            if (d < 1.8f && hitTimer <= 0) {

                hp = Math.max(0, hp - 10);
                hitTimer = 1.25f;

                if (hp <= 0) {

                    screen = DEAD;
                    releaseControls();

                    return;
                }
            }
        }
    }
}
EOF

# ==========================
# PROCEDURAL MESH ENGINE
# ==========================

cat > "$JAVA_DIR/MeshBuilder.java" <<'EOF'
package com.amirreza.northrebirth;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.FloatBuffer;
import java.util.Arrays;

final class MeshBuilder {

    private float[] data = new float[16384];

    private int used;

    void clear() {
        used = 0;
    }

    private void vertex(
        float x, float y, float z,
        int color, float light
    ) {

        if (used + 6 > data.length) {
            data = Arrays.copyOf(data, data.length * 2);
        }

        data[used++] = x;
        data[used++] = y;
        data[used++] = z;

        data[used++] =
            ((color >> 16) & 255) / 255f * light;

        data[used++] =
            ((color >> 8) & 255) / 255f * light;

        data[used++] =
            (color & 255) / 255f * light;
    }

    void triangle(
        float ax, float ay, float az,
        float bx, float by, float bz,
        float cx, float cy, float cz,
        int color, float light
    ) {
        vertex(ax, ay, az, color, light);
        vertex(bx, by, bz, color, light);
        vertex(cx, cy, cz, color, light);
    }

    private void quad(
        float ax, float ay, float az,
        float bx, float by, float bz,
        float cx, float cy, float cz,
        float dx, float dy, float dz,
        int color, float light
    ) {
        triangle(
            ax, ay, az, bx, by, bz,
            cx, cy, cz, color, light
        );

        triangle(
            ax, ay, az, cx, cy, cz,
            dx, dy, dz, color, light
        );
    }

    void box(
        float x, float y, float z,
        float w, float h, float d,
        int color
    ) {

        float a = x - w * .5f;
        float b = x + w * .5f;
        float c = z - d * .5f;
        float e = z + d * .5f;
        float t = y + h;

        quad(
            a,y,e, b,y,e, b,t,e, a,t,e,
            color,.85f
        );

        quad(
            b,y,c, a,y,c, a,t,c, b,t,c,
            color,.69f
        );

        quad(
            a,y,c, a,y,e, a,t,e, a,t,c,
            color,.75f
        );

        quad(
            b,y,e, b,y,c, b,t,c, b,t,e,
            color,.92f
        );

        quad(
            a,t,e, b,t,e, b,t,c, a,t,c,
            color,1f
        );

        quad(
            a,y,c, b,y,c, b,y,e, a,y,e,
            color,.55f
        );
    }

    void cone(
        float x, float y, float z,
        float radius, float height,
        int color, int sides
    ) {

        for (int i = 0; i < sides; i++) {

            double a = i * Math.PI * 2 / sides;
            double b = (i + 1) * Math.PI * 2 / sides;

            triangle(
                x + (float)Math.cos(a) * radius,
                y,
                z + (float)Math.sin(a) * radius,

                x + (float)Math.cos(b) * radius,
                y,
                z + (float)Math.sin(b) * radius,

                x, y + height, z,

                color,
                .75f + .2f * (float)Math.cos(a)
            );
        }
    }

    void roof(
        float x, float y, float z,
        float width, float depth,
        float height
    ) {

        float a = x - width * .5f;
        float b = x + width * .5f;
        float c = z - depth * .5f;
        float d = z + depth * .5f;

        quad(
            a,y,c, x,y+height,c,
            x,y+height,d, a,y,d,
            0xB6CBD9,.87f
        );

        quad(
            b,y,d, x,y+height,d,
            x,y+height,c, b,y,c,
            0xDCE9EF,1f
        );

        triangle(
            a,y,d, b,y,d, x,y+height,d,
            0x674C3C,.9f
        );

        triangle(
            b,y,c, a,y,c, x,y+height,c,
            0x674C3C,.8f
        );
    }

    int count() {
        return used / 6;
    }

    FloatBuffer buffer(FloatBuffer existing) {

        if (existing == null ||
            existing.capacity() < used) {

            existing = ByteBuffer
                .allocateDirect(Math.max(used, 1024) * 4)
                .order(ByteOrder.nativeOrder())
                .asFloatBuffer();
        }

        existing.clear();
        existing.put(data, 0, used);
        existing.flip();

        return existing;
    }
}
EOF

# ==========================
# 3D RENDERER
# ==========================

cat > "$JAVA_DIR/NorthRenderer.java" <<'EOF'
package com.amirreza.northrebirth;

import android.opengl.GLES20;
import android.opengl.GLSurfaceView;
import android.opengl.Matrix;

import java.nio.FloatBuffer;
import java.util.Random;

import javax.microedition.khronos.egl.EGLConfig;
import javax.microedition.khronos.opengles.GL10;

public final class NorthRenderer
    implements GLSurfaceView.Renderer {

    private final GameState game;

    private int program;
    private int position;
    private int color;
    private int mvpLocation;
    private int eyeLocation;
    private int fogLocation;
    private int lightLocation;

    private int worldVbo;
    private int worldCount;

    private final MeshBuilder dynamic = new MeshBuilder();

    private FloatBuffer dynamicBuffer;

    private final float[] projection = new float[16];
    private final float[] view = new float[16];
    private final float[] mvp = new float[16];

    private final float[] snowX = new float[220];
    private final float[] snowY = new float[220];
    private final float[] snowZ = new float[220];

    private static final String VERTEX =
        "uniform mat4 uMVP;" +
        "uniform vec3 uEye;" +
        "attribute vec3 aPosition;" +
        "attribute vec3 aColor;" +
        "varying vec3 vColor;" +
        "varying float vDistance;" +
        "void main(){" +
        " vColor=aColor;" +
        " vDistance=distance(aPosition,uEye);" +
        " gl_Position=uMVP*vec4(aPosition,1.0);" +
        "}";

    private static final String FRAGMENT =
        "precision mediump float;" +
        "uniform vec3 uFog;" +
        "uniform float uLight;" +
        "varying vec3 vColor;" +
        "varying float vDistance;" +
        "void main(){" +
        " float f=smoothstep(20.0,105.0,vDistance);" +
        " vec3 base=vColor*uLight;" +
        " gl_FragColor=vec4(mix(base,uFog,f),1.0);" +
        "}";

    NorthRenderer(GameState game) {

        this.game = game;

        Random r = new Random(77);

        for (int i = 0; i < snowX.length; i++) {

            snowX[i] = r.nextFloat() * 30 - 15;
            snowY[i] = r.nextFloat() * 14;
            snowZ[i] = r.nextFloat() * 30 - 15;
        }
    }

    private int shader(int type, String source) {

        int shader = GLES20.glCreateShader(type);

        GLES20.glShaderSource(shader, source);
        GLES20.glCompileShader(shader);

        int[] ok = new int[1];

        GLES20.glGetShaderiv(
            shader,
            GLES20.GL_COMPILE_STATUS,
            ok, 0
        );

        if (ok[0] == 0) {
            throw new IllegalStateException(
                GLES20.glGetShaderInfoLog(shader)
            );
        }

        return shader;
    }

    @Override
    public void onSurfaceCreated(
        GL10 unused, EGLConfig config
    ) {

        int vs = shader(
            GLES20.GL_VERTEX_SHADER, VERTEX
        );

        int fs = shader(
            GLES20.GL_FRAGMENT_SHADER, FRAGMENT
        );

        program = GLES20.glCreateProgram();

        GLES20.glAttachShader(program, vs);
        GLES20.glAttachShader(program, fs);

        GLES20.glLinkProgram(program);

        int[] ok = new int[1];

        GLES20.glGetProgramiv(
            program,
            GLES20.GL_LINK_STATUS,
            ok, 0
        );

        if (ok[0] == 0) {
            throw new IllegalStateException(
                GLES20.glGetProgramInfoLog(program)
            );
        }

        GLES20.glDeleteShader(vs);
        GLES20.glDeleteShader(fs);

        position = GLES20.glGetAttribLocation(
            program, "aPosition"
        );

        color = GLES20.glGetAttribLocation(
            program, "aColor"
        );

        mvpLocation = GLES20.glGetUniformLocation(
            program, "uMVP"
        );

        eyeLocation = GLES20.glGetUniformLocation(
            program, "uEye"
        );

        fogLocation = GLES20.glGetUniformLocation(
            program, "uFog"
        );

        lightLocation = GLES20.glGetUniformLocation(
            program, "uLight"
        );

        GLES20.glEnable(GLES20.GL_DEPTH_TEST);
        GLES20.glDepthFunc(GLES20.GL_LEQUAL);

        GLES20.glDisable(GLES20.GL_CULL_FACE);

        buildWorld();
    }

    @Override
    public void onSurfaceChanged(
        GL10 unused, int width, int height
    ) {

        GLES20.glViewport(0, 0, width, height);

        Matrix.perspectiveM(
            projection, 0,
            62f,
            width / (float)Math.max(1, height),
            .1f, 180f
        );
    }

    private void buildWorld() {

        MeshBuilder m = new MeshBuilder();

        Random random = new Random(109);

        for (int x = -90; x < 90; x += 2) {

            for (int z = -90; z < 90; z += 2) {

                float a = World.ground(x, z);
                float b = World.ground(x + 2, z);
                float c = World.ground(x + 2, z + 2);
                float d = World.ground(x, z + 2);

                int base =
                    random.nextBoolean()
                    ? 0xD5E1E8
                    : 0xCFDDE6;

                if (x >= -2 && x < 2) {
                    base = 0x8C8C86;
                }

                float shade = .94f
                    + random.nextFloat() * .06f;

                m.triangle(
                    x,a,z,
                    x+2,b,z,
                    x+2,c,z+2,
                    base,shade
                );

                m.triangle(
                    x,a,z,
                    x+2,c,z+2,
                    x,d,z+2,
                    base,shade
                );
            }
        }

        for (int i = 0; i < 42; i++) {

            double angle = i * Math.PI * 2 / 42;

            float radius = 91 + random.nextFloat() * 14;

            float x = (float)Math.cos(angle) * radius;
            float z = (float)Math.sin(angle) * radius;

            float h = 15 + random.nextFloat() * 29;

            m.cone(
                x,-4,z,20,h,
                0x788997,8
            );

            m.cone(
                x,-4+h*.65f,z,
                7.1f,h*.36f,
                0xDFEAF1,8
            );
        }

        for (World.Object3D o : game.world.objects) {

            float x = o.x;
            float z = o.z;
            float y = World.ground(x, z);

            float h = o.height;
            float w = o.width;
            float d = o.depth;

            switch (o.type) {

                case World.TREE:

                    m.box(
                        x,y-.12f,z,
                        .38f,h*.72f,.38f,
                        0x574334
                    );

                    for (int j = 0; j < 3; j++) {

                        float bottom = y + h * (.19f + j * .2f);

                        float radius = h * (.25f - j * .044f);

                        m.cone(
                            x,bottom,z,
                            radius,h*.44f,
                            0x284435,7
                        );

                        m.cone(
                            x,bottom+h*.15f,z,
                            radius*.69f,h*.31f,
                            0xCEDFE6,7
                        );
                    }

                    break;

                case World.ROCK:

                    m.cone(
                        x,y-.2f,z,
                        w*.65f,h+.25f,
                        0x727D85,7
                    );

                    break;

                case World.HOUSE:

                    m.box(
                        x,y-.15f,z,
                        w,h+.15f,d,
                        0x785B46
                    );

                    m.box(
                        x,y,z,
                        w+.08f,.65f,d+.08f,
                        0x696E72
                    );

                    m.roof(
                        x,y+h,z,
                        w+.65f,d+.65f,1.8f
                    );

                    m.box(
                        x,y,z+d*.5f+.03f,
                        1,2,.1f,
                        0x392A23
                    );

                    m.box(
                        x-1.45f,y+1.2f,z+d*.5f+.06f,
                        .65f,.8f,.1f,
                        0xFFBB58
                    );

                    m.box(
                        x+1.45f,y+1.2f,z+d*.5f+.06f,
                        .65f,.8f,.1f,
                        0xFFBE63
                    );

                    m.box(
                        x+w*.5f+.04f,y+1.2f,z,
                        .1f,.8f,.8f,
                        0xFFB958
                    );

                    m.box(
                        x-w*.5f-.04f,y+1.2f,z,
                        .1f,.8f,.8f,
                        0xFFB958
                    );

                    m.box(
                        x+1,y+h,z-.7f,
                        .65f,2,.65f,
                        0x606569
                    );

                    break;

                case World.TOWER:

                    m.box(
                        x,y-.15f,z,
                        w,h+.15f,d,
                        0x777E85
                    );

                    m.box(
                        x,y+h-.4f,z,
                        w+.45f,.5f,d+.45f,
                        0xA8B5BF
                    );

                    for (int a = -1; a <= 1; a++) {

                        m.box(
                            x+a*1.2f,y+h,z-1.35f,
                            .65f,.8f,.5f,
                            0x78818A
                        );

                        m.box(
                            x+a*1.2f,y+h,z+1.35f,
                            .65f,.8f,.5f,
                            0x78818A
                        );
                    }

                    m.box(
                        x,y+h,z,
                        .1f,3,.1f,
                        0x634936
                    );

                    m.box(
                        x+.75f,y+h+1.7f,z,
                        1.5f,1,.08f,
                        0x6E2130
                    );

                    break;

                case World.WALL:

                    m.box(
                        x,y-.15f,z,
                        w,h+.15f,d,
                        0x747D84
                    );

                    m.box(
                        x,y+h,z,
                        w+.1f,.15f,d+.1f,
                        0xD6E3EA
                    );

                    break;
            }
        }

        FloatBuffer buffer = m.buffer(null);

        worldCount = m.count();

        int[] id = new int[1];

        GLES20.glGenBuffers(1, id, 0);

        worldVbo = id[0];

        GLES20.glBindBuffer(
            GLES20.GL_ARRAY_BUFFER,
            worldVbo
        );

        GLES20.glBufferData(
            GLES20.GL_ARRAY_BUFFER,
            buffer.remaining() * 4,
            buffer,
            GLES20.GL_STATIC_DRAW
        );

        GLES20.glBindBuffer(
            GLES20.GL_ARRAY_BUFFER, 0
        );
    }

    private void body(
        float x, float z, float facing,
        int outfit, float walk,
        boolean attacking
    ) {

        float y = World.ground(x, z);

        float rx = (float)Math.cos(facing);
        float rz = (float)Math.sin(facing);

        float fx = (float)Math.sin(facing);
        float fz = -(float)Math.cos(facing);

        float stride = (float)Math.sin(walk) * .18f;

        dynamic.box(
            x,y+.6f,z,
            .67f,.83f,.47f,
            outfit
        );

        dynamic.box(
            x,y+1.43f,z,
            .43f,.44f,.43f,
            0xC79B76
        );

        dynamic.box(
            x,y+1.75f,z,
            .48f,.21f,.48f,
            0x42352F
        );

        dynamic.box(
            x-fx*.27f,y+.32f,z-fz*.27f,
            .63f,1.1f,.16f,
            0x27333F
        );

        for (int side = -1; side <= 1; side += 2) {

            dynamic.box(
                x+rx*.18f*side+fx*stride*side,
                y,
                z+rz*.18f*side+fz*stride*side,
                .24f,.68f,.27f,
                0x332C29
            );

            dynamic.box(
                x+rx*.42f*side,
                y+.72f,
                z+rz*.42f*side,
                .19f,.65f,.23f,
                outfit
            );
        }

        float reach = attacking ? .95f : .25f;

        dynamic.box(
            x+rx*.48f+fx*reach,
            y+.75f,
            z+rz*.48f+fz*reach,
            .09f,1.1f,.09f,
            0xDCE6ED
        );
    }

    @Override
    public void onDrawFrame(GL10 unused) {

        synchronized (game) {

            float x = game.x;
            float z = game.z;

            float t = game.time;

            float sun = game.daylightCycle
                ? .74f + .26f * (float)Math.cos(t * .025f)
                : 1f;

            float skyR = .57f * sun;
            float skyG = .69f * sun;
            float skyB = .79f * sun;

            GLES20.glClearColor(skyR,skyG,skyB,1);

            GLES20.glClear(
                GLES20.GL_COLOR_BUFFER_BIT |
                GLES20.GL_DEPTH_BUFFER_BIT
            );

            float yaw = game.yaw;

            float fx = (float)Math.sin(yaw);
            float fz = -(float)Math.cos(yaw);

            float y = World.ground(x, z);

            float cameraDistance = 5.5f;

            for (float d = .5f; d < 5.5f; d += .25f) {

                if (game.world.blocked(
                    x-fx*d, z-fz*d
                )) {
                    cameraDistance = Math.max(.4f,d-.25f);
                    break;
                }
            }

            float cx = x - fx * cameraDistance;
            float cz = z - fz * cameraDistance;

            float cy = y + 1.65f +
                cameraDistance * game.pitch;

            cy = Math.max(
                cy,
                World.ground(cx,cz) + .6f
            );

            Matrix.setLookAtM(
                view,0,
                cx,cy,cz,
                x+fx*1.2f,y+1.15f,z+fz*1.2f,
                0,1,0
            );

            Matrix.multiplyMM(
                mvp,0,
                projection,0,
                view,0
            );

            GLES20.glUseProgram(program);

            GLES20.glUniformMatrix4fv(
                mvpLocation,1,false,mvp,0
            );

            GLES20.glUniform3f(
                eyeLocation,cx,cy,cz
            );

            GLES20.glUniform3f(
                fogLocation,skyR,skyG,skyB
            );

            GLES20.glUniform1f(
                lightLocation,sun
            );

            GLES20.glEnableVertexAttribArray(position);
            GLES20.glEnableVertexAttribArray(color);

            GLES20.glBindBuffer(
                GLES20.GL_ARRAY_BUFFER,
                worldVbo
            );

            GLES20.glVertexAttribPointer(
                position,3,GLES20.GL_FLOAT,
                false,24,0
            );

            GLES20.glVertexAttribPointer(
                color,3,GLES20.GL_FLOAT,
                false,24,12
            );

            GLES20.glDrawArrays(
                GLES20.GL_TRIANGLES,0,worldCount
            );

            GLES20.glBindBuffer(
                GLES20.GL_ARRAY_BUFFER,0
            );

            dynamic.clear();

            float animation =
                Math.abs(game.moveX)+Math.abs(game.moveY)>.1f
                ? game.walking : 0;

            body(
                x,z,game.facing,
                0x476A86,
                animation,
                game.attackTimer>.18f
            );

            body(-2,5,3.14f,0x586D7D,0,false);

            body(2,1,3.14f,0x926A35,0,false);

            if (game.enemyHp > 0) {

                float angle = (float)Math.atan2(
                    x-game.enemyX,
                    game.enemyZ-z
                );

                body(
                    game.enemyX,
                    game.enemyZ,
                    angle,
                    0x902E2A,
                    0,false
                );
            }

            if (game.quest < 3) {

                dynamic.box(
                    0,0,-28,
                    1,.65f,.75f,
                    0x79502D
                );

                dynamic.box(
                    0,.65f,-28,
                    1.05f,.12f,.8f,
                    0xCDA04C
                );
            }

            if (game.snow) {

                for (int i = 0; i < snowX.length; i++) {

                    float sx = x + snowX[i]
                        + (float)Math.sin(t+i)*.25f;

                    float sz = z + snowZ[i];

                    float sy = y +
                        (snowY[i]+14-(t*1.8f)%14)%14;

                    dynamic.triangle(
                        sx-.022f,sy,sz,
                        sx+.022f,sy,sz,
                        sx,sy+.08f,sz,
                        0xFFFFFF,1f
                    );
                }
            }

            dynamicBuffer = dynamic.buffer(dynamicBuffer);

            dynamicBuffer.position(0);

            GLES20.glVertexAttribPointer(
                position,3,GLES20.GL_FLOAT,
                false,24,dynamicBuffer
            );

            dynamicBuffer.position(3);

            GLES20.glVertexAttribPointer(
                color,3,GLES20.GL_FLOAT,
                false,24,dynamicBuffer
            );

            GLES20.glDrawArrays(
                GLES20.GL_TRIANGLES,
                0,dynamic.count()
            );
        }
    }
}
EOF

# ==========================
# HUD AND TOUCH CONTROLS
# ==========================

cat > "$JAVA_DIR/GameHud.java" <<'EOF'
package com.amirreza.northrebirth;

import android.app.Activity;
import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Typeface;
import android.graphics.RectF;
import android.view.MotionEvent;
import android.view.View;

public final class GameHud extends View {

    private final GameState game;

    private final Paint p =
        new Paint(Paint.ANTI_ALIAS_FLAG);

    private final RectF rect = new RectF();

    private static final int GOLD = 0xFFE4C58B;
    private static final int WHITE = 0xFFF1F4F5;
    private static final int DARK = 0xD917212B;

    private float scale = 1;
    private float width = 960;
    private float height = 540;

    private int joystick = -1;
    private int camera = -1;

    private float cameraX;
    private float cameraY;

    private long last;
    private boolean running;

    GameHud(Context context, GameState game) {

        super(context);

        this.game = game;

        setFocusable(true);

        setBackgroundColor(0x00000000);

        p.setTypeface(Typeface.SERIF);
    }

    private final Runnable loop = new Runnable() {

        @Override
        public void run() {

            if (!running) return;

            long now = System.nanoTime();

            float dt = last == 0
                ? .016f
                : (now-last)/1_000_000_000f;

            last = now;

            synchronized (game) {
                game.update(dt);
            }

            invalidate();

            postOnAnimation(this);
        }
    };

    void startLoop() {

        if (running) return;

        running = true;
        last = 0;

        postOnAnimation(loop);
    }

    void stopLoop() {

        running = false;

        removeCallbacks(loop);

        joystick = -1;
        camera = -1;
    }

    @Override
    protected void onSizeChanged(
        int w,int h,int oldW,int oldH
    ) {

        scale = Math.max(
            .01f,
            Math.min(w/860f,h/540f)
        );

        width = w/scale;
        height = h/scale;
    }

    private void text(
        Canvas c,String value,
        float x,float y,float size,
        int color,boolean center
    ) {

        p.setStyle(Paint.Style.FILL);
        p.setColor(color);
        p.setTextSize(size);

        p.setTextAlign(
            center ? Paint.Align.CENTER : Paint.Align.LEFT
        );

        p.setShadowLayer(3,1,2,0xCC000000);

        c.drawText(value,x,y,p);

        p.clearShadowLayer();
    }

    private void panel(
        Canvas c,float x,float y,
        float w,float h,int color
    ) {

        rect.set(x,y,x+w,y+h);

        p.setStyle(Paint.Style.FILL);
        p.setColor(color);

        c.drawRoundRect(rect,8,8,p);
    }

    private void button(
        Canvas c,String value,
        float x,float y,float w,float h
    ) {

        panel(c,x,y,w,h,DARK);

        p.setStyle(Paint.Style.STROKE);
        p.setStrokeWidth(1.5f);
        p.setColor(GOLD);

        c.drawRoundRect(rect,8,8,p);

        text(
            c,value,x+w*.5f,y+h*.5f+6,
            17,GOLD,true
        );
    }

    private void circle(
        Canvas c,float x,float y,
        float radius,int color
    ) {

        p.setStyle(Paint.Style.FILL);
        p.setColor(color);

        c.drawCircle(x,y,radius,p);
    }

    private void action(
        Canvas c,String value,
        float x,float y,float radius
    ) {

        circle(c,x,y,radius,0xB51B2833);

        p.setStyle(Paint.Style.STROKE);
        p.setStrokeWidth(2);
        p.setColor(GOLD);

        c.drawCircle(x,y,radius,p);

        text(c,value,x,y+5,14,WHITE,true);
    }

    private void menu(Canvas c) {

        c.drawColor(0xA40A111A);

        float cx = width*.5f;
        float top = height*.5f-234;

        text(
            c,"LORD OF THE NORTH",
            cx,top+42,43,GOLD,true
        );

        text(
            c,"R E B I R T H",
            cx,top+73,17,WHITE,true
        );

        String[] labels = {
            "NEW GAME",
            game.hasSave()
                ? "CONTINUE"
                : "CONTINUE - NO SAVE",
            "SETTINGS",
            "HOW TO PLAY",
            "DEVELOPERS",
            "EXIT"
        };

        for (int i=0;i<labels.length;i++) {

            button(
                c,labels[i],
                cx-145,top+99+i*53,
                290,43
            );
        }

        text(
            c,"FIRST SNOW  /  V0.1.0",
            cx,top+445,13,0xFFBFCBD5,true
        );
    }

    private void minimap(Canvas c) {

        float mx = width-91;
        float my = 91;

        circle(c,mx,my,62,0xC7192B34);

        p.setColor(GOLD);
        p.setStyle(Paint.Style.STROKE);
        p.setStrokeWidth(2);

        c.drawCircle(mx,my,62,p);

        text(c,"N",mx,my-44,13,WHITE,true);

        for (World.Object3D o : game.world.objects) {

            if (o.type != World.HOUSE &&
                o.type != World.TOWER) {
                continue;
            }

            float dx = (o.x-game.x)*1.45f;
            float dz = (o.z-game.z)*1.45f;

            if (dx*dx+dz*dz < 2500) {

                circle(
                    c,mx+dx,my+dz,
                    3,0xFFAD9D80
                );
            }
        }

        if (game.enemyHp>0) {

            float dx = (game.enemyX-game.x)*1.45f;
            float dz = (game.enemyZ-game.z)*1.45f;

            if (dx*dx+dz*dz<2500) {
                circle(c,mx+dx,my+dz,4,0xFFEE5544);
            }
        }

        circle(c,mx,my,5,WHITE);

        p.setColor(GOLD);
        p.setStrokeWidth(3);

        c.drawLine(
            mx,my,
            mx+(float)Math.sin(game.yaw)*15,
            my-(float)Math.cos(game.yaw)*15,
            p
        );
    }

    private void gameplay(Canvas c) {

        panel(c,29,20,237,75,0x98131E28);

        text(
            c,"HP",40,45,14,WHITE,false
        );

        panel(c,75,32,174,15,0xFF351E24);

        panel(
            c,75,32,
            174*game.hp/100f,
            15,0xFFB43840
        );

        text(
            c,"STA",40,75,13,WHITE,false
        );

        panel(c,75,62,174,12,0xFF20372F);

        panel(
            c,75,62,
            174*game.stamina/100f,
            12,0xFF559D72
        );

        text(
            c,"Gold: "+game.gold+
            "   Renown: "+game.renown,
            32,117,15,GOLD,false
        );

        text(
            c,game.location(),
            width/2,37,23,WHITE,true
        );

        text(
            c,"THE MISSING COURIER",
            33,154,16,GOLD,false
        );

        text(
            c,game.questText(),
            33,177,14,WHITE,false
        );

        minimap(c);

        float jx=125;
        float jy=height-116;

        circle(c,jx,jy,76,0x5A162331);

        p.setColor(0xA4D6E3EC);
        p.setStyle(Paint.Style.STROKE);
        p.setStrokeWidth(2);

        c.drawCircle(jx,jy,76,p);

        circle(
            c,
            jx+game.moveX*49,
            jy-game.moveY*49,
            30,0xA8B6CAD6
        );

        action(
            c,"ATTACK",
            width-102,height-112,56
        );

        action(
            c,"USE",
            width-214,height-82,40
        );

        action(
            c,"BAG",
            width-70,height-226,32
        );

        action(
            c,"HEAL",
            width-176,height-203,32
        );

        button(
            c,"II",
            width-173,20,42,37
        );

        text(
            c,game.interaction(),
            width-214,height-135,
            14,WHITE,true
        );

        if (game.enemyHp>0 &&
            GameState.distance(
                game.x,game.z,
                game.enemyX,game.enemyZ
            )<10) {

            text(
                c,"BANDIT",
                width/2,77,16,0xFFFF8B81,true
            );

            panel(
                c,width/2-75,85,
                150,9,0xFF3A2024
            );

            panel(
                c,width/2-75,85,
                150*game.enemyHp/75f,
                9,0xFFBE4141
            );
        }
    }

    private void overlay(Canvas c) {

        float cx=width*.5f;
        float cy=height*.5f;

        c.drawColor(0x85081018);

        panel(
            c,cx-290,cy-176,
            580,352,0xEC15212C
        );

        String title="";
        String line1="";
        String line2="";
        String line3="";
        String primary="BACK";

        switch(game.screen) {

            case GameState.PAUSE:

                title="PAUSED";

                text(c,title,cx,cy-112,31,GOLD,true);

                button(c,"RESUME",cx-125,cy-75,250,44);
                button(c,"SAVE GAME",cx-125,cy-19,250,44);
                button(c,"SETTINGS",cx-125,cy+37,250,44);
                button(c,"MAIN MENU",cx-125,cy+93,250,44);

                return;

            case GameState.SETTINGS:

                title="SETTINGS";

                text(c,title,cx,cy-112,31,GOLD,true);

                button(
                    c,
                    "SNOW: "+(game.snow?"ON":"OFF"),
                    cx-140,cy-65,280,45
                );

                button(
                    c,
                    "DAY CYCLE: "+
                    (game.daylightCycle?"ON":"OFF"),
                    cx-140,cy-5,280,45
                );

                button(c,"BACK",cx-140,cy+78,280,45);

                return;

            case GameState.HELP:

                title="HOW TO PLAY";

                line1="Left thumb: move. Right side: rotate camera.";
                line2="USE: talk, trade and collect quest items.";
                line3="ATTACK: fight. HEAL: use a health potion.";

                break;

            case GameState.CREDITS:

                title="DEVELOPERS";

                line1="AmirReza - Game Director & Creator";
                line2="Raha - Creative & Technical Assistant";
                line3="North Engine / First Snow";

                break;

            case GameState.DIALOG:

                title="VILLAGE GUARD";

                if(game.quest==0) {

                    line1="Our courier vanished on the northern road.";
                    line2="A bandit was seen beyond the village gate.";
                    line3="Find the sealed letter and bring it back.";

                    primary="ACCEPT QUEST";

                } else if(game.quest==3) {

                    line1="You have returned with the letter!";
                    line2="The village owes you a debt.";
                    line3="Reward: 50 Gold and 10 Renown.";

                    primary="CLAIM REWARD";

                } else if(game.quest==4) {

                    line1="You have earned our trust, traveler.";
                    line2="The road to Frostwatch lies ahead.";

                } else {

                    line1="Follow the road north through the gate.";
                    line2=game.questText();
                }

                break;

            case GameState.SHOP:

                title="RAVENCREST MERCHANT";

                line1="Health potion - 10 Gold";
                line2="Your gold: "+game.gold;
                line3="Potions owned: "+game.potions;

                primary="BUY POTION";

                break;

            case GameState.INVENTORY:

                title="INVENTORY";

                line1="Iron sword     /     Traveler's cloak";
                line2="Health potions: "+game.potions;

                line3=game.quest==3
                    ?"Quest item: Sealed letter"
                    :"Gold: "+game.gold;

                primary="USE POTION";

                break;

            case GameState.DEAD:

                title="YOU HAVE FALLEN";

                line1="The northern wilderness is unforgiving.";
                line2="Return to your last saved journey.";

                primary="LOAD SAVE";

                break;
        }

        text(c,title,cx,cy-116,28,GOLD,true);

        text(c,line1,cx,cy-56,17,WHITE,true);
        text(c,line2,cx,cy-23,17,WHITE,true);
        text(c,line3,cx,cy+10,17,WHITE,true);

        button(
            c,primary,cx-126,cy+46,252,42
        );

        if(game.screen==GameState.SHOP ||
           game.screen==GameState.DIALOG ||
           game.screen==GameState.INVENTORY ||
           game.screen==GameState.DEAD) {

            button(
                c,
                game.screen==GameState.DEAD
                    ?"MAIN MENU":"CLOSE",
                cx-126,cy+101,252,40
            );
        }
    }

    @Override
    protected void onDraw(Canvas c) {

        super.onDraw(c);

        c.save();
        c.scale(scale,scale);

        synchronized(game) {

            if(game.screen==GameState.MENU) {
                menu(c);
            } else {

                if(game.active) gameplay(c);

                if(game.screen!=GameState.PLAY) {
                    overlay(c);
                }

                if(game.messageTimer>0 &&
                    game.screen==GameState.PLAY) {

                    panel(
                        c,width/2-220,
                        height-58,440,34,
                        0xB81A232B
                    );

                    text(
                        c,game.message,width/2,
                        height-35,15,GOLD,true
                    );
                }
            }
        }

        c.restore();
    }

    private boolean hit(
        float x,float y,
        float left,float top,
        float w,float h
    ) {
        return x>=left && x<=left+w &&
               y>=top && y<=top+h;
    }

    private boolean near(
        float x,float y,
        float cx,float cy,float radius
    ) {
        float dx=x-cx;
        float dy=y-cy;

        return dx*dx+dy*dy<=radius*radius;
    }

    private void moveStick(float x,float y) {

        float dx=(x-125)/62f;
        float dy=(height-116-y)/62f;

        float len=(float)Math.sqrt(dx*dx+dy*dy);

        if(len>1) {
            dx/=len;
            dy/=len;
        }

        game.moveX=dx;
        game.moveY=dy;
    }

    private void menuTouch(float x,float y) {

        float cx=width/2;
        float top=height/2-234;

        for(int i=0;i<6;i++) {

            if(!hit(
                x,y,cx-145,
                top+99+i*53,290,43
            )) continue;

            game.previousScreen=GameState.MENU;

            switch(i) {

                case 0:
                    game.newGame();
                    break;

                case 1:
                    game.load();
                    break;

                case 2:
                    game.screen=GameState.SETTINGS;
                    break;

                case 3:
                    game.screen=GameState.HELP;
                    break;

                case 4:
                    game.screen=GameState.CREDITS;
                    break;

                case 5:
                    ((Activity)getContext()).finish();
                    break;
            }

            return;
        }
    }

    private void overlayTouch(float x,float y) {

        float cx=width/2;
        float cy=height/2;

        if(game.screen==GameState.PAUSE) {

            if(hit(x,y,cx-125,cy-75,250,44)) {
                game.screen=GameState.PLAY;

            } else if(hit(x,y,cx-125,cy-19,250,44)) {

                game.save();
                game.screen=GameState.PLAY;
                game.notifyPlayer("Game saved");

            } else if(hit(x,y,cx-125,cy+37,250,44)) {

                game.previousScreen=GameState.PAUSE;
                game.screen=GameState.SETTINGS;

            } else if(hit(x,y,cx-125,cy+93,250,44)) {

                game.returnToMenu();
            }

            return;
        }

        if(game.screen==GameState.SETTINGS) {

            if(hit(x,y,cx-140,cy-65,280,45)) {

                game.snow=!game.snow;
                game.save();

            } else if(hit(x,y,cx-140,cy-5,280,45)) {

                game.daylightCycle=!game.daylightCycle;
                game.save();

            } else if(hit(x,y,cx-140,cy+78,280,45)) {

                game.back();
            }

            return;
        }

        if(hit(x,y,cx-126,cy+46,252,42)) {

            switch(game.screen) {

                case GameState.DIALOG:
                    game.dialogueAction();
                    break;

                case GameState.SHOP:
                    game.buyPotion();
                    break;

                case GameState.INVENTORY:
                    game.usePotion();
                    break;

                case GameState.DEAD:
                    game.load();
                    break;

                default:
                    game.back();
                    break;
            }

        } else if(hit(x,y,cx-126,cy+101,252,40)) {

            if(game.screen==GameState.DEAD) {

                game.active=false;
                game.screen=GameState.MENU;

            } else if(game.screen==GameState.SHOP ||
                      game.screen==GameState.DIALOG ||
                      game.screen==GameState.INVENTORY) {

                game.back();
            }
        }
    }

    @Override
    public boolean onTouchEvent(MotionEvent event) {

        synchronized(game) {

            int action=event.getActionMasked();
            int index=event.getActionIndex();

            if(action==MotionEvent.ACTION_CANCEL) {

                joystick=-1;
                camera=-1;

                game.releaseControls();

                return true;
            }

            if(action==MotionEvent.ACTION_UP ||
               action==MotionEvent.ACTION_POINTER_UP) {

                int id=event.getPointerId(index);

                if(id==joystick) {

                    joystick=-1;
                    game.releaseControls();
                }

                if(id==camera) camera=-1;

                return true;
            }

            if(action==MotionEvent.ACTION_DOWN ||
               action==MotionEvent.ACTION_POINTER_DOWN) {

                float x=event.getX(index)/scale;
                float y=event.getY(index)/scale;

                int id=event.getPointerId(index);

                if(game.screen==GameState.MENU) {

                    menuTouch(x,y);
                    return true;
                }

                if(game.screen!=GameState.PLAY) {

                    overlayTouch(x,y);
                    return true;
                }

                if(hit(
                    x,y,width-173,20,42,37
                )) {

                    game.back();

                    joystick=-1;
                    camera=-1;

                } else if(near(
                    x,y,width-102,height-112,60
                )) {

                    game.attack();

                } else if(near(
                    x,y,width-214,height-82,44
                )) {

                    game.interact();

                    if(game.screen!=GameState.PLAY) {
                        joystick=-1;
                        camera=-1;
                    }

                } else if(near(
                    x,y,width-70,height-226,36
                )) {

                    game.releaseControls();

                    joystick=-1;
                    camera=-1;

                    game.screen=GameState.INVENTORY;

                } else if(near(
                    x,y,width-176,height-203,36
                )) {

                    game.usePotion();

                } else if(x<width*.42f &&
                          y>height*.46f &&
                          joystick==-1) {

                    joystick=id;
                    moveStick(x,y);

                } else if(camera==-1) {

                    camera=id;
                    cameraX=x;
                    cameraY=y;
                }

                return true;
            }

            if(action==MotionEvent.ACTION_MOVE &&
               game.screen==GameState.PLAY) {

                for(int i=0;i<event.getPointerCount();i++) {

                    int id=event.getPointerId(i);

                    float x=event.getX(i)/scale;
                    float y=event.getY(i)/scale;

                    if(id==joystick) {

                        moveStick(x,y);

                    } else if(id==camera) {

                        game.yaw+=(x-cameraX)*.0078f;

                        game.pitch=Math.max(
                            .04f,
                            Math.min(
                                .85f,
                                game.pitch+(y-cameraY)*.004f
                            )
                        );

                        cameraX=x;
                        cameraY=y;
                    }
                }
            }
        }

        return true;
    }
}
EOF

# ==========================
# GITHUB ACTIONS
# ==========================

cat > .github/workflows/build.yml <<'EOF'
name: Build Lord Of The North

on:
  workflow_dispatch:
  push:
    branches:
      - main
      - rebirth

permissions:
  contents: read

jobs:
  android:
    runs-on: ubuntu-latest
    timeout-minutes: 30

    steps:

      - name: Checkout project
        uses: actions/checkout@v4

      - name: Setup Java 17
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'

      - name: Setup Android SDK
        uses: android-actions/setup-android@v3

      - name: Install Android 35
        run: |
          sdkmanager "platforms;android-35" "build-tools;35.0.0"

      - name: Setup Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: '8.9'

      - name: Generate Gradle wrapper
        run: |
          gradle wrapper --gradle-version 8.9
          chmod +x gradlew

      - name: Compile debug APK
        run: |
          ./gradlew :app:assembleDebug --stacktrace

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: LORD-OF-THE-NORTH-REBIRTH-V0.1.0
          path: app/build/outputs/apk/debug/app-debug.apk
          if-no-files-found: error
          retention-days: 30

      - name: Upload generated wrapper
        uses: actions/upload-artifact@v4
        with:
          name: Gradle-Wrapper-8.9
          path: |
            gradlew
            gradlew.bat
            gradle/wrapper/
EOF

# ==========================
# GIT IGNORE
# ==========================

cat > .gitignore <<'EOF'
.gradle/
.idea/
build/
app/build/
local.properties
*.iml
*.apk
*.aab
*.jks
*.keystore
.DS_Store
EOF

# ==========================
# README
# ==========================

cat > README.md <<'EOF'
# LORD OF THE NORTH — REBIRTH

Version 0.1.0 — First Snow

Game Director & Creator:
AmirReza

Creative & Technical Assistant:
Raha

## Technology

- Java 17
- Android SDK 35
- OpenGL ES 2.0
- Android Gradle Plugin 8.7.3
- Gradle 8.9

## Build

The GitHub Actions workflow generates the Gradle
wrapper and builds a debug APK.

With Android SDK and Gradle 8.9 installed locally:

    gradle wrapper --gradle-version 8.9
    ./gradlew :app:assembleDebug

APK output:

    app/build/outputs/apk/debug/app-debug.apk

## First Quest

1. Start a new game.
2. Walk north toward the village guard.
3. Press USE to accept the quest.
4. Follow the central road through the gate.
5. Defeat the bandit.
6. Recover the sealed letter from the chest.
7. Return to the guard.
8. Claim the quest reward.

## Development Status

Initial implementation.
Compilation and Android runtime testing required.
EOF

echo ""
echo "========================================"
echo " LORD OF THE NORTH - REBIRTH"
echo " Project source generated."
echo "========================================"
echo ""
echo "Path: $ROOT"
echo ""
echo "Generated Java files:"
find app/src/main/java -name '*.java'
echo ""
echo "Source line counts:"
find app/src/main/java -name '*.java' -exec wc -l {} +
echo ""
echo "Ready for GitHub Actions build."
echo "No previous project files were modified."
