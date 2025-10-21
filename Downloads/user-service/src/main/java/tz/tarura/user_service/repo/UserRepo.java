package tz.tarura.user_service.repo;

import org.springframework.data.jpa.repository.JpaRepository;
import tz.tarura.user_service.model.User;

import java.util.Optional;

public interface UserRepo extends JpaRepository<User, Long> {
    Optional<User> findByEmail(String email);
}
