package acidburnhelper.mixin;

import acidburnhelper.Effects;
import net.irisshaders.iris.gl.uniform.FloatSupplier;
import net.irisshaders.iris.gl.uniform.UniformHolder;
import net.irisshaders.iris.gl.uniform.UniformUpdateFrequency;
import net.irisshaders.iris.uniforms.FrameUpdateNotifier;
import net.irisshaders.iris.uniforms.IrisExclusiveUniforms;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Unique;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** Gives every shader pack ten more numbers to ask for: acidEffects0 .. acidEffects9, four effects in each. */
@Mixin(value = IrisExclusiveUniforms.class, remap = false)
public abstract class IrisUniformsMixin {
    /** Iris for 1.21.9 and newer. */
    @Inject(method = "addIrisExclusiveUniforms(Lnet/irisshaders/iris/gl/uniform/UniformHolder;Lnet/irisshaders/iris/uniforms/FrameUpdateNotifier;)V", at = @At("TAIL"), remap = false, require = 0)
    private static void acidburnhelper$add(UniformHolder uniforms, FrameUpdateNotifier updates, CallbackInfo ci) {
        acidburnhelper$all(uniforms);
    }

    /** Iris before that. */
    @Inject(method = "addIrisExclusiveUniforms(Lnet/irisshaders/iris/gl/uniform/UniformHolder;)V", at = @At("TAIL"), remap = false, require = 0)
    private static void acidburnhelper$addOld(UniformHolder uniforms, CallbackInfo ci) {
        acidburnhelper$all(uniforms);
    }

    @Unique
    private static void acidburnhelper$all(UniformHolder uniforms) {
        uniforms.uniform1f(UniformUpdateFrequency.ONCE, "acidEffectsMod", (FloatSupplier) () -> 1.0F);
        for (int i = 0; i < 10; i++) {
            int group = i;
            uniforms.uniform4f(UniformUpdateFrequency.PER_TICK, "acidEffects" + group, () -> Effects.four(group));
        }
    }
}
