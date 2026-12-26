package acideffects.mixin;

import acideffects.Effects;
import net.irisshaders.iris.gl.uniform.UniformHolder;
import net.irisshaders.iris.gl.uniform.UniformUpdateFrequency;
import net.irisshaders.iris.uniforms.FrameUpdateNotifier;
import net.irisshaders.iris.uniforms.IrisExclusiveUniforms;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** Gives every shader pack ten more numbers to ask for: acidEffects0 .. acidEffects9, four effects in each. */
@Mixin(value = IrisExclusiveUniforms.class, remap = false)
public abstract class IrisUniformsMixin {
    @Inject(method = "addIrisExclusiveUniforms", at = @At("TAIL"), remap = false)
    private static void acideffects$add(UniformHolder uniforms, FrameUpdateNotifier updates, CallbackInfo ci) {
        uniforms.uniform1f(UniformUpdateFrequency.ONCE, "acidEffectsMod", (net.irisshaders.iris.gl.uniform.FloatSupplier) () -> 1.0F);
        for (int i = 0; i < 10; i++) {
            int group = i;
            uniforms.uniform4f(UniformUpdateFrequency.PER_TICK, "acidEffects" + group, () -> Effects.four(group));
        }
    }
}
