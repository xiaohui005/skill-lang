package org.apache.ibatis.annotations;
import java.lang.annotation.*;
@Target(ElementType.PARAMETER) @Retention(RetentionPolicy.RUNTIME)
public @interface Param { String value() default ""; }
