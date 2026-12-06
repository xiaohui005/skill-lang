package org.apache.ibatis.annotations;
import java.lang.annotation.*;
@Target(ElementType.METHOD) @Retention(RetentionPolicy.RUNTIME)
public @interface Insert { String[] value(); }
