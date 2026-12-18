package com.api.mapamorada.configuracao;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.SecurityFilterChain;

/**
 * Segurança PROVISÓRIA, só para desenvolvimento: libera tudo.
 * Sem esta classe, o Spring Security bloqueia todas as rotas com uma senha gerada na hora.
 * TODO: trocar por login de verdade (papéis COMPRADOR, CORRETOR, IMOBILIARIA e ADMINISTRADOR) antes de publicar.
 */
@Configuration
public class ConfiguracaoSeguranca {

    @Bean
    SecurityFilterChain filtroDeSeguranca(HttpSecurity http) throws Exception {
        http
            .csrf(csrf -> csrf.disable())
            .authorizeHttpRequests(rotas -> rotas.anyRequest().permitAll());
        return http.build();
    }
}
