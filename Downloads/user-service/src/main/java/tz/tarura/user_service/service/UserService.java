package tz.tarura.user_service.service;

import org.springframework.http.ResponseEntity;
import org.springframework.security.core.userdetails.UserDetails;
import tz.tarura.user_service.dto.*;
import java.util.List;
import java.util.Optional;

public interface UserService {

    UserDTO register(UserDTO userDTO);
    String verify(AuthRequest authRequest);
    ResponseEntity<?> changePassword(String authorizationHeader, String currentPassword, String newPassword);
    UserDTO toggleUserStatus(long id);
    Optional<UserDTO> findById(long id);
    List<UserDTO> list();
    UserDTO updateUser(long id, UserDTO userDTO);

    UserDetails loadUserByUsername(String email);
}
