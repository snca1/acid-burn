package acideffects;

import java.util.Collection;
import java.util.HashMap;
import java.util.Map;
import net.minecraft.client.Minecraft;
import net.minecraft.world.effect.MobEffectInstance;
import org.joml.Vector4f;

/** The levels of the potion effects on you (1 for level I, 0 for none), one number for each, in the order of Slots.NAMES. */
public final class Effects {
    private static final String PREFIX = "effect.minecraft.";
    private static final Map<String, Integer> SLOT = new HashMap<>();
    static {
        for (int i = 0; i < Slots.NAMES.length; i++) SLOT.put(PREFIX + Slots.NAMES[i], i);
    }

    private Effects() {}

    /** Four of them at a time, as the shader reads them. */
    public static Vector4f four(int group) {
        var player = Minecraft.getInstance().player;
        return player == null ? new Vector4f(0.0F) : of(player.getActiveEffects(), group);
    }

    static Vector4f of(Collection<MobEffectInstance> effects, int group) {
        float[] v = new float[4];
        for (MobEffectInstance e : effects) {
            var kind = e.getEffect().value();
            // the last two are for effects of other mods: the good ones and the bad ones
            int slot = SLOT.getOrDefault(kind.getDescriptionId(), Slots.NAMES.length + (kind.isBeneficial() ? 0 : 1));
            if (slot / 4 == group) v[slot % 4] = Math.max(v[slot % 4], e.getAmplifier() + 1);
        }
        return new Vector4f(v[0], v[1], v[2], v[3]);
    }
}
