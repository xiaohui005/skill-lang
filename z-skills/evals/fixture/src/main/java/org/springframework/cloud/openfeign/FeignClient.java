package org.springframework.cloud.openfeign;
import java.lang.annotation.*;
@Target(ElementType.TYPE) @Retention(RetentionPolicy.RUNTIME)
public @interface FeignClient { String name() default ""; String value() default ""; }
