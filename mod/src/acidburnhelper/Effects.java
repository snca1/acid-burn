package acidburnhelper;

import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.Collection;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.joml.Vector4f;

/**
 * The levels of the potion effects on you (1 for level I, 0 for none), one number for each, in the order of Slots.NAMES.
 * The game is asked by name, never compiled against: one jar then fits every version. Each thing has two names, the game's own
 * (NeoForge, and Fabric since 26.1) and Fabric's for the versions before that.
 */
public final class Effects {
    private static final String PREFIX = "effect.minecraft.";
    private static final Map<String, Integer> SLOT = new HashMap<>();
    static {
        for (int i = 0; i < Slots.NAMES.length; i++) SLOT.put(PREFIX + Slots.NAMES[i], i);
    }

    private static Method game, active, effect, level, value, id, good;
    private static Field player;
    private static boolean broken;

    private Effects() {}

    /** Four of them at a time, as the shader reads them. */
    public static Vector4f four(int group) {
        if (broken) return new Vector4f(0.0F);
        try {
            if (player == null) find();
            Object me = player.get(game.invoke(null));
            return me == null ? new Vector4f(0.0F) : of((Collection<?>) active.invoke(me), group);
        } catch (ReflectiveOperationException | RuntimeException e) {
            broken = true; // (never worth stopping the game for: the pack still has the few effects Iris itself tells it)
            System.err.println("[acidburn-helper] can't read the potion effects in this version of the game: " + e);
            return new Vector4f(0.0F);
        }
    }

    static void find() throws ReflectiveOperationException {
        Class<?> client;
        try {
            client = Class.forName("net.minecraft.client.Minecraft");
        } catch (ClassNotFoundException e) {
            client = Class.forName("net.minecraft.class_310");
        }
        game = method(client, "getInstance", "method_1551");
        Field f;
        try {
            f = client.getField("player");
        } catch (NoSuchFieldException e) {
            f = client.getField("field_1724");
        }
        active = method(f.getType(), "getActiveEffects", "method_6026");
        player = f;
    }

    static Vector4f of(Collection<?> effects, int group) throws ReflectiveOperationException {
        float[] v = new float[4];
        for (Object e : List.copyOf(effects)) {
            if (level == null) {
                effect = method(e.getClass(), "getEffect", "method_5579");
                level = method(e.getClass(), "getAmplifier", "method_5578");
            }
            Object kind = effect.invoke(e);
            if (value == null && good == null) {
                try {
                    value = method(effect.getReturnType(), "value", "comp_349"); // (up to 1.20.4 there is no holder around it)
                } catch (NoSuchMethodException none) {
                    value = null;
                }
            }
            if (value != null) kind = value.invoke(kind);
            if (good == null) {
                id = method(kind.getClass(), "getDescriptionId", "method_5567");
                good = method(kind.getClass(), "isBeneficial", "method_5573");
            }
            // the last two are for effects of other mods: the good ones and the bad ones
            int slot = SLOT.getOrDefault((String) id.invoke(kind), Slots.NAMES.length + ((Boolean) good.invoke(kind) ? 0 : 1));
            if (slot / 4 == group) v[slot % 4] = Math.max(v[slot % 4], (Integer) level.invoke(e) + 1);
        }
        return new Vector4f(v[0], v[1], v[2], v[3]);
    }

    /** The method without arguments that has one of these names, from the class that had it first (others may override it). */
    private static Method method(Class<?> in, String... names) throws NoSuchMethodException {
        for (String name : names) {
            Method found = null;
            for (Class<?> c = in; c != null; c = c.getSuperclass()) {
                try {
                    found = c.getDeclaredMethod(name);
                } catch (NoSuchMethodException e) {
                    // further up, then
                }
            }
            if (found != null) return found;
        }
        throw new NoSuchMethodException(in.getName() + "." + names[0]);
    }
}
